import Foundation
import SwiftSyntax
import SwiftParser

// MARK: - Configuration

enum ProjectMode: String {
    case distributed  // Multiple Package.swift files (default)
    case monorepo     // Single Package.swift with multiple targets
}

struct Configuration {
    let appName: String
    let projectRoot: URL
    let modulesDirectory: URL
    let mode: ProjectMode
    let graphOnly: Bool
    let dependencyGraphOnly: Bool
    
    static func parse() -> Configuration {
        let arguments = CommandLine.arguments
        
        // Default values
        var appName = "AppShell"
        var projectRoot: URL?
        var modulesPath: String?
        var mode: ProjectMode = .distributed
        var graphOnly = false
        var dependencyGraphOnly = false
        
        // Parse arguments
        var i = 1
        while i < arguments.count {
            let arg = arguments[i]
            
            switch arg {
            case "--app", "-a":
                if i + 1 < arguments.count {
                    appName = arguments[i + 1]
                    i += 2
                } else {
                    printUsageAndExit("Missing value for \(arg)")
                }
                
            case "--project", "-p":
                if i + 1 < arguments.count {
                    projectRoot = URL(fileURLWithPath: arguments[i + 1])
                    i += 2
                } else {
                    printUsageAndExit("Missing value for \(arg)")
                }
                
            case "--modules", "-m":
                if i + 1 < arguments.count {
                    modulesPath = arguments[i + 1]
                    i += 2
                } else {
                    printUsageAndExit("Missing value for \(arg)")
                }
                
            case "--mode":
                if i + 1 < arguments.count {
                    let modeStr = arguments[i + 1].lowercased()
                    switch modeStr {
                    case "distributed", "dist", "d":
                        mode = .distributed
                    case "monorepo", "mono", "m":
                        mode = .monorepo
                    default:
                        printUsageAndExit("Invalid mode '\(modeStr)'. Use 'distributed' or 'monorepo'")
                    }
                    i += 2
                } else {
                    printUsageAndExit("Missing value for \(arg)")
                }
                
            case "--help", "-h":
                printUsageAndExit(nil)
                
            case "--graph", "-g":
                graphOnly = true
                i += 1
                
            case "--dependency-graph", "-dg":
                dependencyGraphOnly = true
                i += 1
                
            default:
                // If no flag, treat as project root for backwards compatibility
                if projectRoot == nil {
                    projectRoot = URL(fileURLWithPath: arg)
                }
                i += 1
            }
        }
        
        // Default project root: find by searching upward for a directory with Modules/ or app Package.swift
        let resolvedProjectRoot = projectRoot ?? findProjectRoot()
        
        // Default modules directory: {projectRoot}/Modules (or Sources for monorepo)
        let resolvedModulesDir: URL
        if let modulesPath = modulesPath {
            if modulesPath.hasPrefix("/") {
                resolvedModulesDir = URL(fileURLWithPath: modulesPath)
            } else {
                resolvedModulesDir = resolvedProjectRoot.appendingPathComponent(modulesPath)
            }
        } else {
            // Default based on mode
            resolvedModulesDir = resolvedProjectRoot.appendingPathComponent(mode == .monorepo ? "Sources" : "Modules")
        }
        
        return Configuration(
            appName: appName,
            projectRoot: resolvedProjectRoot,
            modulesDirectory: resolvedModulesDir,
            mode: mode,
            graphOnly: graphOnly,
            dependencyGraphOnly: dependencyGraphOnly
        )
    }
    
    static func printUsageAndExit(_ error: String?) -> Never {
        if let error = error {
            print("Error: \(error)\n")
        }
        
        print("""
        DependencyChecker - Validates dependency injection requirements
        
        USAGE:
            DependencyChecker [OPTIONS] [PROJECT_ROOT]
        
        OPTIONS:
            -a, --app <name>        App name (default: AppShell)
                                    Used to identify the root module for dependency registration
            
            -p, --project <path>    Project root directory (default: parent of current directory)
                                    The root directory containing your app and modules
            
            -m, --modules <path>    Modules/Sources directory (default: {project}/Modules or {project}/Sources)
                                    Can be absolute or relative to project root
            
            --mode <mode>           Project structure mode (default: distributed)
                                    - distributed (dist, d): Multiple Package.swift files
                                    - monorepo (mono, m): Single Package.swift with multiple targets
            
            -g, --graph             Print only the module dependency graph and exit
            
            -dg, --dependency-graph Print the dependency injection graph (modules with DI containers,
                                    their requirements, and registrations) and exit
            
            -h, --help              Show this help message
        
        EXAMPLES:
            # Run with defaults (distributed mode, from DependencyChecker directory)
            swift run DependencyChecker
            
            # Specify app name
            swift run DependencyChecker --app MyApp
            
            # Monorepo mode (single Package.swift)
            swift run DependencyChecker --mode monorepo --project /path/to/MyPackage
            
            # Distributed mode with all options
            swift run DependencyChecker --app MyApp --project /path/to/MyProject --modules Packages/Modules
            
            # Short form
            swift run DependencyChecker -a MyApp -p /path/to/MyProject -m Modules
        
        MODES:
            distributed (default):
                - Multiple Package.swift files throughout the project
                - Each module is a separate SwiftPM package
                - Dependencies defined via .package(path: "...") and .product(name:package:)
                - Module names derived from package names
            
            monorepo:
                - Single Package.swift at project root
                - Multiple targets in one package
                - Dependencies defined via .target(name: "...") between targets
                - Module names derived from target names
                - Sources expected at Sources/{TargetName}/ (or custom path:)
        
        NOTES:
            - The app name is used to identify the root module (e.g., "AppShell" -> "AppRoot")
            - @DependencyRequirements macros are analyzed for requirements
            - register* calls are analyzed for provisions
            - provideInput calls are analyzed for input provisions
        """)
        
        exit(error == nil ? 0 : 1)
    }
}

/// Finds the project root by searching from the current directory.
/// Looks for a directory that contains a valid "Modules" folder or Sources for monorepo.
func findProjectRoot() -> URL {
    let fileManager = FileManager.default
    let cwd = URL(fileURLWithPath: fileManager.currentDirectoryPath)
    
    // First, check if current directory is already a valid project root
    if isValidProjectRoot(cwd) {
        return cwd
    }
    
    // Walk up the directory tree looking for a valid project root
    var currentDir = cwd
    for _ in 0..<10 {
        let parent = currentDir.deletingLastPathComponent()
        if parent.path == currentDir.path {
            break // Reached filesystem root
        }
        currentDir = parent
        
        if isValidProjectRoot(currentDir) {
            return currentDir
        }
    }
    
    // Fallback: return current working directory
    return cwd
}

/// Checks if a directory is a valid project root
func isValidProjectRoot(_ dir: URL) -> Bool {
    let fileManager = FileManager.default
    
    // Skip .build directories
    if dir.path.contains("/.build/") {
        return false
    }
    
    // Check for Modules folder with a Package.swift (distributed mode)
    let modulesPath = dir.appendingPathComponent("Modules")
    let modulesPackage = modulesPath.appendingPathComponent("Package.swift")
    if fileManager.fileExists(atPath: modulesPackage.path) {
        return true
    }
    
    // Check for Modules folder containing subdirectories with Package.swift
    if fileManager.fileExists(atPath: modulesPath.path),
       let contents = try? fileManager.contentsOfDirectory(at: modulesPath, includingPropertiesForKeys: nil) {
        for item in contents {
            let subPackage = item.appendingPathComponent("Package.swift")
            if fileManager.fileExists(atPath: subPackage.path) {
                return true
            }
        }
    }
    
    // Check for monorepo: Package.swift (not DependencyChecker) with Sources directory
    let packagePath = dir.appendingPathComponent("Package.swift")
    let sourcesPath = dir.appendingPathComponent("Sources")
    if fileManager.fileExists(atPath: packagePath.path),
       fileManager.fileExists(atPath: sourcesPath.path) {
        if let content = try? String(contentsOf: packagePath, encoding: .utf8),
           !content.contains("name: \"DependencyChecker\"") {
            return true
        }
    }
    
    return false
}

struct Dependency: Hashable {
    let type: String
    let key: String?
}

struct InputDependency: Hashable {
    let type: String
}

/// Tracks where a provideInput call was found
struct ProvidedInput {
    let type: String
    let module: String
    let file: String
    let line: Int
}

// MARK: - Module Graph (unified for both modes)

/// Represents a module (either a package or a target)
struct ModuleInfo {
    let name: String
    let sourcePath: String  // Path to the Sources directory for this module
    let dependencies: [String] // Names of modules this depends on
}

/// Builds and queries the module dependency graph (works for both modes)
class ModuleGraph {
    private var modules: [String: ModuleInfo] = [:] // moduleName -> ModuleInfo
    private var dependents: [String: Set<String>] = [:] // moduleName -> modules that depend on it
    
    func addModule(_ info: ModuleInfo) {
        modules[info.name] = info
    }
    
    /// Call after all modules are added to build the reverse lookup
    func buildDependentsGraph() {
        dependents = [:]
        for (moduleName, info) in modules {
            for dep in info.dependencies {
                dependents[dep, default: []].insert(moduleName)
            }
        }
    }
    
    /// Returns all ancestor modules (modules that depend on this one, transitively)
    /// These are the modules "above" in the DI hierarchy that could provide dependencies/inputs
    func ancestors(of moduleName: String) -> Set<String> {
        var result = Set<String>()
        var queue = [moduleName]
        var visited = Set<String>()
        
        while !queue.isEmpty {
            let current = queue.removeFirst()
            guard !visited.contains(current) else { continue }
            visited.insert(current)
            
            // Find modules that depend on current (i.e., modules that import current)
            if let parents = dependents[current] {
                for parent in parents {
                    result.insert(parent)
                    queue.append(parent)
                }
            }
        }
        
        return result
    }
    
    /// Returns direct dependencies for a module (what it imports)
    func directDependencies(of moduleName: String) -> [String] {
        modules[moduleName]?.dependencies ?? []
    }
    
    /// Returns direct dependents for a module (who imports it)
    func directDependents(of moduleName: String) -> [String] {
        Array(dependents[moduleName] ?? [])
    }
    
    /// Returns the source path for a module
    func sourcePath(of moduleName: String) -> String? {
        modules[moduleName]?.sourcePath
    }
    
    var allModuleNames: [String] {
        Array(modules.keys)
    }
    
    /// Find which module a file belongs to based on path
    func moduleForFile(at path: String) -> String? {
        for (name, info) in modules {
            if path.hasPrefix(info.sourcePath) {
                return name
            }
        }
        return nil
    }
    
    /// Returns all paths from root modules to the target module.
    /// A path is represented as an array of module names from root to target (inclusive).
    /// Root modules are modules that have no dependents (nothing imports them).
    func allPathsToModule(_ targetModule: String, rootModuleNames: Set<String>) -> [[String]] {
        var allPaths: [[String]] = []
        
        // DFS to find all paths from target back to roots
        func findPaths(current: String, currentPath: [String], visited: Set<String>) {
            let pathWithCurrent = [current] + currentPath
            
            // Check if we've reached a root module
            if rootModuleNames.contains(current) {
                allPaths.append(pathWithCurrent)
                return
            }
            
            // Get modules that depend on current (parents in the import hierarchy)
            let parents = directDependents(of: current)
            
            // If no parents but not a root, this is a disconnected module - still record the path
            if parents.isEmpty {
                allPaths.append(pathWithCurrent)
                return
            }
            
            // Continue searching through each parent
            for parent in parents {
                // Avoid cycles
                guard !visited.contains(parent) else { continue }
                var newVisited = visited
                newVisited.insert(parent)
                findPaths(current: parent, currentPath: pathWithCurrent, visited: newVisited)
            }
        }
        
        findPaths(current: targetModule, currentPath: [], visited: [targetModule])
        return allPaths
    }
}

// MARK: - Distributed Mode Parser (multiple Package.swift files)

class DistributedPackageParser: SyntaxVisitor {
    var packageName: String?
    var targetDependencies: [String: [String]] = [:] // targetName -> [packageNames from .product()]
    
    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        let calledExpr = node.calledExpression.trimmedDescription
        
        // Package(name: "...", ...)
        if calledExpr == "Package" {
            for arg in node.arguments {
                if arg.label?.text == "name",
                   let stringLiteral = arg.expression.as(StringLiteralExprSyntax.self),
                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                    packageName = segment.content.text
                }
            }
            return .visitChildren
        }
        
        // .target(name: "...", dependencies: [...])
        if calledExpr == ".target" {
            var targetName: String?
            var deps: [String] = []
            
            for arg in node.arguments {
                if arg.label?.text == "name",
                   let stringLiteral = arg.expression.as(StringLiteralExprSyntax.self),
                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                    targetName = segment.content.text
                }
                
                if arg.label?.text == "dependencies",
                   let array = arg.expression.as(ArrayExprSyntax.self) {
                    for element in array.elements {
                        // .product(name: "...", package: "...")
                        if let call = element.expression.as(FunctionCallExprSyntax.self),
                           call.calledExpression.trimmedDescription == ".product" {
                            for productArg in call.arguments {
                                if productArg.label?.text == "package",
                                   let stringLiteral = productArg.expression.as(StringLiteralExprSyntax.self),
                                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                                    deps.append(segment.content.text)
                                }
                            }
                        }
                    }
                }
            }
            
            if let name = targetName {
                targetDependencies[name] = deps
            }
            return .skipChildren
        }
        
        return .visitChildren
    }
    
    /// Returns the dependencies for the "main" target
    func mainTargetDependencies() -> [String] {
        if let name = packageName, let deps = targetDependencies[name] {
            return deps
        }
        return targetDependencies.values.max(by: { $0.count < $1.count }) ?? []
    }
}

func parseDistributedPackage(at url: URL) -> ModuleInfo? {
    do {
        let content = try String(contentsOf: url, encoding: .utf8)
        let sourceFile = Parser.parse(source: content)
        let parser = DistributedPackageParser(viewMode: .sourceAccurate)
        parser.walk(sourceFile)
        
        guard let name = parser.packageName else { return nil }
        
        // Skip umbrella packages without matching target
        let hasMatchingTarget = parser.targetDependencies.keys.contains(name)
        if !hasMatchingTarget {
            return nil
        }
        
        let packageDir = url.deletingLastPathComponent()
        let sourcePath = packageDir.appendingPathComponent("Sources/\(name)").path
        
        return ModuleInfo(
            name: name,
            sourcePath: sourcePath,
            dependencies: parser.mainTargetDependencies()
        )
    } catch {
        print("Error parsing Package.swift at \(url.path): \(error)")
        return nil
    }
}

// MARK: - Monorepo Mode Parser (single Package.swift with multiple targets)

class MonorepoPackageParser: SyntaxVisitor {
    var packageName: String?
    var targets: [TargetInfo] = []
    private let packageDir: URL
    
    struct TargetInfo {
        let name: String
        let path: String? // Custom path if specified
        let dependencies: [String] // Target names (from .target(name:)) and product names
    }
    
    init(packageDir: URL) {
        self.packageDir = packageDir
        super.init(viewMode: .sourceAccurate)
    }
    
    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        let calledExpr = node.calledExpression.trimmedDescription
        
        // Package(name: "...", ...)
        if calledExpr == "Package" {
            for arg in node.arguments {
                if arg.label?.text == "name",
                   let stringLiteral = arg.expression.as(StringLiteralExprSyntax.self),
                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                    packageName = segment.content.text
                }
            }
            return .visitChildren
        }
        
        // .target(name: "...", dependencies: [...], path: "...")
        // .executableTarget(name: "...", ...)
        // .testTarget(name: "...", ...)
        if calledExpr == ".target" || calledExpr == ".executableTarget" || calledExpr == ".testTarget" {
            var targetName: String?
            var customPath: String?
            var deps: [String] = []
            
            for arg in node.arguments {
                // name: "..."
                if arg.label?.text == "name",
                   let stringLiteral = arg.expression.as(StringLiteralExprSyntax.self),
                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                    targetName = segment.content.text
                }
                
                // path: "..."
                if arg.label?.text == "path",
                   let stringLiteral = arg.expression.as(StringLiteralExprSyntax.self),
                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                    customPath = segment.content.text
                }
                
                // dependencies: [...]
                if arg.label?.text == "dependencies",
                   let array = arg.expression.as(ArrayExprSyntax.self) {
                    for element in array.elements {
                        // String literal: "TargetName"
                        if let stringLiteral = element.expression.as(StringLiteralExprSyntax.self),
                           let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                            deps.append(segment.content.text)
                        }
                        
                        // .target(name: "...")
                        if let call = element.expression.as(FunctionCallExprSyntax.self),
                           call.calledExpression.trimmedDescription == ".target" {
                            for targetArg in call.arguments {
                                if targetArg.label?.text == "name",
                                   let stringLiteral = targetArg.expression.as(StringLiteralExprSyntax.self),
                                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                                    deps.append(segment.content.text)
                                }
                            }
                        }
                        
                        // .product(name: "...", package: "...") - external dependency
                        if let call = element.expression.as(FunctionCallExprSyntax.self),
                           call.calledExpression.trimmedDescription == ".product" {
                            // For monorepo, we track the product name, not package
                            // (external packages aren't part of the internal dependency graph)
                            for productArg in call.arguments {
                                if productArg.label?.text == "name",
                                   let stringLiteral = productArg.expression.as(StringLiteralExprSyntax.self),
                                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                                    // Only add if it might be an internal target
                                    // (we'll filter later based on known targets)
                                    deps.append(segment.content.text)
                                }
                            }
                        }
                        
                        // .byName(name: "...")
                        if let call = element.expression.as(FunctionCallExprSyntax.self),
                           call.calledExpression.trimmedDescription == ".byName" {
                            for byNameArg in call.arguments {
                                if byNameArg.label?.text == "name",
                                   let stringLiteral = byNameArg.expression.as(StringLiteralExprSyntax.self),
                                   let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self) {
                                    deps.append(segment.content.text)
                                }
                            }
                        }
                    }
                }
            }
            
            if let name = targetName {
                targets.append(TargetInfo(
                    name: name,
                    path: customPath,
                    dependencies: deps
                ))
            }
            return .skipChildren
        }
        
        return .visitChildren
    }
}

func parseMonorepoPackage(at url: URL) -> [ModuleInfo] {
    do {
        let content = try String(contentsOf: url, encoding: .utf8)
        let sourceFile = Parser.parse(source: content)
        let packageDir = url.deletingLastPathComponent()
        let parser = MonorepoPackageParser(packageDir: packageDir)
        parser.walk(sourceFile)
        
        // Get all target names for filtering
        let allTargetNames = Set(parser.targets.map { $0.name })
        
        return parser.targets.map { target in
            // Determine source path
            let sourcePath: String
            if let customPath = target.path {
                sourcePath = packageDir.appendingPathComponent(customPath).path
            } else {
                sourcePath = packageDir.appendingPathComponent("Sources/\(target.name)").path
            }
            
            // Filter dependencies to only include known internal targets
            let internalDeps = target.dependencies.filter { allTargetNames.contains($0) }
            
            return ModuleInfo(
                name: target.name,
                sourcePath: sourcePath,
                dependencies: internalDeps
            )
        }
    } catch {
        print("Error parsing Package.swift at \(url.path): \(error)")
        return []
    }
}

// MARK: - Main Analyzer

class DependencyAnalyzer: SyntaxVisitor {
    var requirements: [String: [Dependency]] = [:]
    var inputRequirements: [String: [InputDependency]] = [:]
    var provisions: [String: [Dependency]] = [:]
    var modulesWithDependencyContainer: Set<String> = []  // Tracks all modules with DependencyRequirements
    private var currentFilePath: String = ""
    private let appName: String
    private let moduleGraph: ModuleGraph
    
    /// Tracks whether we're inside a struct that conforms to DependencyRequirements
    private var isInsideDependencyRequirementsStruct: Bool = false
    
    init(appName: String, moduleGraph: ModuleGraph) {
        self.appName = appName
        self.moduleGraph = moduleGraph
        super.init(viewMode: .sourceAccurate)
    }

    func analyze(file: URL) {
        self.currentFilePath = file.path
        do {
            let content = try String(contentsOf: file, encoding: .utf8)
            let sourceFile = Parser.parse(source: content)
            walk(sourceFile)
        } catch {
            print("Error parsing file \(file.path): \(error)")
        }
    }
    
    private func currentModuleName() -> String {
        // First try to find module via graph
        if let moduleName = moduleGraph.moduleForFile(at: currentFilePath) {
            return moduleName
        }
        // Fallback to path-based detection
        return moduleName(for: currentFilePath, appName: appName, moduleGraph: moduleGraph)
    }
    
    /// Checks if a struct conforms to DependencyRequirements
    private func conformsToDependencyRequirements(_ node: StructDeclSyntax) -> Bool {
        guard let inheritanceClause = node.inheritanceClause else {
            return false
        }
        return inheritanceClause.inheritedTypes.contains { inherited in
            inherited.type.trimmedDescription == "DependencyRequirements"
        }
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        // Check for @DependencyRequirements macro (existing behavior)
        for attributeElement in node.attributes {
            if let attribute = attributeElement.as(AttributeSyntax.self),
               attribute.attributeName.as(IdentifierTypeSyntax.self)?.name.text == "DependencyRequirements" {
                let module = currentModuleName()
                modulesWithDependencyContainer.insert(module)  // Track this module
                let newRequirements = parseRequirementsFromAttribute(attribute)
                let newInputRequirements = parseInputRequirementsFromAttribute(attribute)
                requirements[module, default: []].append(contentsOf: newRequirements)
                inputRequirements[module, default: []].append(contentsOf: newInputRequirements)
            }
        }
        
        // Track if we're inside a DependencyRequirements-conforming struct
        // (for hand-written property detection)
        if conformsToDependencyRequirements(node) {
            isInsideDependencyRequirementsStruct = true
            modulesWithDependencyContainer.insert(currentModuleName())  // Track this module
        }
        
        return .visitChildren
    }
    
    override func visitPost(_ node: StructDeclSyntax) {
        // Reset when leaving a DependencyRequirements struct
        if conformsToDependencyRequirements(node) {
            isInsideDependencyRequirementsStruct = false
        }
    }
    
    override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
        // Only look at properties inside DependencyRequirements-conforming structs
        guard isInsideDependencyRequirementsStruct else {
            return .visitChildren
        }
        
        // Check each binding in the variable declaration
        for binding in node.bindings {
            guard let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else {
                continue
            }
            
            let propertyName = identifier.identifier.text
            
            // Handle: let requirements: [Requirement] = [...]
            // or: var requirements: [Requirement] = [...]
            if propertyName == "requirements" {
                if let initializer = binding.initializer,
                   let array = initializer.value.as(ArrayExprSyntax.self) {
                    let module = currentModuleName()
                    let newRequirements = parseRequirementsFromArray(array)
                    requirements[module, default: []].append(contentsOf: newRequirements)
                }
            }
            
            // Handle: let inputRequirements: [InputRequirement] = [...]
            // or: var inputRequirements: [InputRequirement] = [...]
            if propertyName == "inputRequirements" {
                if let initializer = binding.initializer,
                   let array = initializer.value.as(ArrayExprSyntax.self) {
                    let module = currentModuleName()
                    let newInputRequirements = parseInputRequirementsFromArray(array)
                    inputRequirements[module, default: []].append(contentsOf: newInputRequirements)
                }
            }
        }
        
        return .visitChildren
    }

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        guard node.name.text == "registerDependencies" else {
            return .visitChildren
        }
        let module = currentModuleName()
        let visitor = RegistrationVisitor(viewMode: .sourceAccurate)
        visitor.walk(node)
        provisions[module, default: []].append(contentsOf: visitor.registrations)
        return .skipChildren
    }
    
    // MARK: - Parsing from @DependencyRequirements attribute

    private func parseRequirementsFromAttribute(_ attribute: AttributeSyntax) -> [Dependency] {
        guard let arguments = attribute.arguments?.as(LabeledExprListSyntax.self),
              let firstArg = arguments.first,
              firstArg.label == nil,
              let array = firstArg.expression.as(ArrayExprSyntax.self) else {
            return []
        }
        return parseRequirementsFromArray(array)
    }
    
    private func parseInputRequirementsFromAttribute(_ attribute: AttributeSyntax) -> [InputDependency] {
        guard let arguments = attribute.arguments?.as(LabeledExprListSyntax.self) else {
            return []
        }
        
        guard let inputsArg = arguments.first(where: { $0.label?.text == "inputs" }),
              let array = inputsArg.expression.as(ArrayExprSyntax.self) else {
            return []
        }
        
        return parseInputRequirementsFromArray(array)
    }
    
    // MARK: - Parsing from array literals (shared between macro and hand-written)
    
    private func parseRequirementsFromArray(_ array: ArrayExprSyntax) -> [Dependency] {
        return array.elements.compactMap { element -> Dependency? in
            guard let call = element.expression.as(FunctionCallExprSyntax.self),
                  call.calledExpression.trimmedDescription == "Requirement" else {
                return nil
            }
            guard let typeArg = call.arguments.first,
                  let member = typeArg.expression.as(MemberAccessExprSyntax.self),
                  member.declName.baseName.text == "self",
                  let base = member.base else {
                return nil
            }
            let type = base.trimmedDescription
            let keyArg = call.arguments.dropFirst().first { $0.label?.text == "key" }
            let key = keyArg?.expression.trimmedDescription
            return Dependency(type: type, key: key)
        }
    }
    
    private func parseInputRequirementsFromArray(_ array: ArrayExprSyntax) -> [InputDependency] {
        return array.elements.compactMap { element -> InputDependency? in
            guard let call = element.expression.as(FunctionCallExprSyntax.self),
                  call.calledExpression.trimmedDescription == "InputRequirement" else {
                return nil
            }
            guard let typeArg = call.arguments.first,
                  let member = typeArg.expression.as(MemberAccessExprSyntax.self),
                  member.declName.baseName.text == "self",
                  let base = member.base else {
                return nil
            }
            let type = base.trimmedDescription
            return InputDependency(type: type)
        }
    }
}

// MARK: - Registration Visitor

class RegistrationVisitor: SyntaxVisitor {
    var registrations: [Dependency] = []

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        guard let calledExpression = node.calledExpression.as(MemberAccessExprSyntax.self) else {
            return .visitChildren
        }
        let functionName = calledExpression.declName.baseName.text
        guard functionName.starts(with: "register") else {
            return .visitChildren
        }
        guard let typeArg = node.arguments.first?.expression.as(MemberAccessExprSyntax.self),
              typeArg.declName.baseName.text == "self",
              let type = typeArg.base?.trimmedDescription else {
            return .visitChildren
        }
        let keyArg = node.arguments.first { $0.label?.text == "key" }
        let key = keyArg?.expression.trimmedDescription
        registrations.append(Dependency(type: type, key: key))
        return .skipChildren
    }
}

// MARK: - ProvideInput Visitor

class ProvideInputVisitor: SyntaxVisitor {
    var providedInputs: [ProvidedInput] = []
    private let filePath: String
    private let moduleName: String
    private let sourceLocationConverter: SourceLocationConverter
    
    init(filePath: String, moduleName: String, source: String) {
        self.filePath = filePath
        self.moduleName = moduleName
        let sourceFile = Parser.parse(source: source)
        self.sourceLocationConverter = SourceLocationConverter(fileName: filePath, tree: sourceFile)
        super.init(viewMode: .sourceAccurate)
    }
    
    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        guard let calledExpression = node.calledExpression.as(MemberAccessExprSyntax.self),
              calledExpression.declName.baseName.text == "provideInput" else {
            return .visitChildren
        }
        
        if let typeArg = node.arguments.first?.expression.as(MemberAccessExprSyntax.self),
           typeArg.declName.baseName.text == "self",
           let base = typeArg.base {
            let inputType = base.trimmedDescription
            let location = sourceLocationConverter.location(for: node.positionAfterSkippingLeadingTrivia)
            
            providedInputs.append(ProvidedInput(
                type: inputType,
                module: moduleName,
                file: filePath,
                line: location.line
            ))
        }
        
        return .skipChildren
    }
}

// MARK: - Helper Functions

func moduleName(for path: String, appName: String, moduleGraph: ModuleGraph) -> String {
    // First try graph-based lookup
    if let name = moduleGraph.moduleForFile(at: path) {
        return name
    }
    
    // Fallback: path-based detection
    let components = path.components(separatedBy: "/")
    
    // Look for Sources/{TargetName}/ pattern
    if let sourcesIndex = components.lastIndex(of: "Sources") {
        if sourcesIndex + 1 < components.count {
            return components[sourcesIndex + 1]
        }
    }
    
    // Check if this is the app root (contains the app name in path but not in Modules/Sources)
    if path.contains("/\(appName)/") && !path.contains("/Modules/") && !path.contains("/Sources/") {
        return "AppRoot"
    }
    
    // For app target in monorepo
    if path.contains("/Sources/\(appName)/") {
        return appName
    }
    
    return "Unknown"
}

func findSwiftFiles(at url: URL) -> [URL] {
    var files: [URL] = []
    if let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
        for case let fileURL as URL in enumerator {
            if fileURL.pathExtension == "swift" && fileURL.lastPathComponent != "Package.swift" {
                files.append(fileURL)
            }
        }
    }
    return files
}

func findPackageSwiftFiles(at url: URL) -> [URL] {
    var files: [URL] = []
    if let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
        for case let fileURL as URL in enumerator {
            if fileURL.lastPathComponent == "Package.swift" {
                files.append(fileURL)
            }
        }
    }
    return files
}

// MARK: - Main Execution

func main() {
    // Parse configuration from command line
    let config = Configuration.parse()
    
    print("DependencyChecker")
    print(String(repeating: "-", count: 60))
    print("App Name:    \(config.appName)")
    print("Project:     \(config.projectRoot.path)")
    print("Modules:     \(config.modulesDirectory.path)")
    print("Mode:        \(config.mode.rawValue)")
    print(String(repeating: "-", count: 60))
    
    // Verify paths exist
    var isDirectory: ObjCBool = false
    guard FileManager.default.fileExists(atPath: config.projectRoot.path, isDirectory: &isDirectory), isDirectory.boolValue else {
        print("Error: Project root does not exist or is not a directory: \(config.projectRoot.path)")
        exit(1)
    }
    
    // For monorepo, modules directory might be Sources which should exist
    // For distributed, Modules directory should exist
    if !FileManager.default.fileExists(atPath: config.modulesDirectory.path, isDirectory: &isDirectory) {
        print("Warning: Modules directory does not exist: \(config.modulesDirectory.path)")
        print("         Continuing with project root for file scanning...")
    }
    
    // MARK: - Build Module Graph
    
    print("\nBuilding module dependency graph (\(config.mode.rawValue) mode)...")
    let moduleGraph = ModuleGraph()
    
    switch config.mode {
    case .distributed:
        // Find all Package.swift files
        let packageFiles = findPackageSwiftFiles(at: config.projectRoot)
        for packageFile in packageFiles {
            if let info = parseDistributedPackage(at: packageFile) {
                moduleGraph.addModule(info)
            }
        }
        
    case .monorepo:
        // Parse the single Package.swift at project root
        let packageSwiftURL = config.projectRoot.appendingPathComponent("Package.swift")
        if FileManager.default.fileExists(atPath: packageSwiftURL.path) {
            let modules = parseMonorepoPackage(at: packageSwiftURL)
            for module in modules {
                moduleGraph.addModule(module)
            }
        } else {
            print("Error: No Package.swift found at \(packageSwiftURL.path)")
            exit(1)
        }
    }
    
    // Build reverse lookup after all modules are loaded
    moduleGraph.buildDependentsGraph()
    
    print("Found \(moduleGraph.allModuleNames.count) modules: \(moduleGraph.allModuleNames.sorted().joined(separator: ", "))")
    
    // If --graph flag is set, print the graph and exit early
    if config.graphOnly {
        print("\n" + String(repeating: "=", count: 60))
        print("MODULE DEPENDENCY GRAPH")
        print(String(repeating: "=", count: 60))
        
        for moduleName in moduleGraph.allModuleNames.sorted() {
            let deps = moduleGraph.directDependencies(of: moduleName)
            if deps.isEmpty {
                print("\n  \(moduleName): (no dependencies)")
            } else {
                print("\n  \(moduleName):")
                for dep in deps.sorted() {
                    print("    -> \(dep)")
                }
            }
        }
        print("")
        exit(0)
    }
    
    // MARK: - Analyze Swift Files
    
    let files = findSwiftFiles(at: config.projectRoot)
    print("Found \(files.count) Swift files to analyze.")

    let moduleAnalyzer = DependencyAnalyzer(appName: config.appName, moduleGraph: moduleGraph)
    var allProvisions: [String: [Dependency]] = [:]
    var allProvidedInputs: [String: [ProvidedInput]] = [:] // module -> inputs provided in that module

    for file in files {
        let currentModule = moduleName(for: file.path, appName: config.appName, moduleGraph: moduleGraph)
        
        do {
            let content = try String(contentsOf: file, encoding: .utf8)
            let sourceFile = Parser.parse(source: content)

            if currentModule != "AppRoot" && currentModule != config.appName {
                moduleAnalyzer.analyze(file: file)
            }

            let registrationVisitor = RegistrationVisitor(viewMode: .sourceAccurate)
            registrationVisitor.walk(sourceFile)
            if !registrationVisitor.registrations.isEmpty {
                allProvisions[currentModule, default: []].append(contentsOf: registrationVisitor.registrations)
            }
            
            // Find provideInput calls in ALL modules (not just AppRoot)
            let provideInputVisitor = ProvideInputVisitor(filePath: file.path, moduleName: currentModule, source: content)
            provideInputVisitor.walk(sourceFile)
            if !provideInputVisitor.providedInputs.isEmpty {
                allProvidedInputs[currentModule, default: []].append(contentsOf: provideInputVisitor.providedInputs)
            }
            
        } catch {
            print("Error processing file \(file.path): \(error)")
        }
    }
    
    let allRequirements = moduleAnalyzer.requirements
    let allInputRequirements = moduleAnalyzer.inputRequirements
    let allModulesWithDependencyContainer = moduleAnalyzer.modulesWithDependencyContainer
    
    // If --dependency-graph flag is set, print the DI-focused graph and exit
    if config.dependencyGraphOnly {
        print("\n" + String(repeating: "=", count: 60))
        print("DEPENDENCY INJECTION GRAPH")
        print(String(repeating: "=", count: 60))
        
        // Include AppRoot/appName in the set of DI modules for traversal
        var diModules = allModulesWithDependencyContainer
        diModules.insert("AppRoot")
        diModules.insert(config.appName)
        
        // Helper function to print a module with its DI info at a given depth
        func printModule(_ moduleName: String, depth: Int, visited: inout Set<String>) {
            guard !visited.contains(moduleName) else { return }
            visited.insert(moduleName)
            
            let indent = String(repeating: "  ", count: depth)
            if depth > 0 {
                print("") // Blank line before nested modules
                print("\(indent)--> \(moduleName)")
            } else {
                print("\(config.appName) (AppRoot)")
            }
            
            // Print requirements
            if let reqs = allRequirements[moduleName], !reqs.isEmpty {
                print("\(indent)  Requirements:")
                for req in reqs {
                    print("\(indent)    - \(req.type)\(req.key.map { " (key: \($0))" } ?? "")")
                }
            }
            
            // Print input requirements
            if let inputs = allInputRequirements[moduleName], !inputs.isEmpty {
                print("\(indent)  Input Requirements:")
                for input in inputs {
                    print("\(indent)    - \(input.type)")
                }
            }
            
            // Print provisions (registrations)
            var provs = allProvisions[moduleName] ?? []
            // For AppRoot, also include provisions from config.appName
            if moduleName == "AppRoot" {
                provs = provs + (allProvisions[config.appName] ?? [])
            }
            if !provs.isEmpty {
                print("\(indent)  Registers:")
                for prov in provs {
                    print("\(indent)    - \(prov.type)\(prov.key.map { " (key: \($0))" } ?? "")")
                }
            }
            
            // Print provided inputs
            var providedInputs = allProvidedInputs[moduleName] ?? []
            // For AppRoot, also include inputs from config.appName
            if moduleName == "AppRoot" {
                providedInputs = providedInputs + (allProvidedInputs[config.appName] ?? [])
            }
            if !providedInputs.isEmpty {
                print("\(indent)  Provides Inputs:")
                for input in providedInputs {
                    print("\(indent)    - \(input.type)")
                }
            }
            
            // Recursively print dependencies that are also DI modules
            let deps = moduleGraph.directDependencies(of: moduleName)
            let diDeps = Set(deps).filter { diModules.contains($0) }.sorted()
            for dep in diDeps {
                printModule(dep, depth: depth + 1, visited: &visited)
            }
        }
        
        // Find DI modules that are "roots" - not a dependency of any other DI module
        // These should be printed as direct children of AppRoot
        let diRoots = diModules.filter { moduleName in
            // Skip AppRoot and appName
            guard moduleName != "AppRoot" && moduleName != config.appName else { return false }
            // Check if any other DI module depends on this one
            let dependents = moduleGraph.directDependents(of: moduleName)
            let diDependents = dependents.filter { diModules.contains($0) }
            return diDependents.isEmpty
        }.sorted()
        
        // Start by printing AppRoot
        var visited = Set<String>()
        print("\(config.appName) (AppRoot)")
        visited.insert("AppRoot")
        visited.insert(config.appName)
        
        // Print AppRoot's provisions (registrations)
        let rootProvisions = (allProvisions["AppRoot"] ?? []) + (allProvisions[config.appName] ?? [])
        if !rootProvisions.isEmpty {
            print("  Registers:")
            for prov in rootProvisions {
                print("    - \(prov.type)\(prov.key.map { " (key: \($0))" } ?? "")")
            }
        }
        
        // Print AppRoot's provided inputs
        let rootInputs = (allProvidedInputs["AppRoot"] ?? []) + (allProvidedInputs[config.appName] ?? [])
        if !rootInputs.isEmpty {
            print("  Provides Inputs:")
            for input in rootInputs {
                print("    - \(input.type)")
            }
        }
        
        // Print each DI root as a child of AppRoot (depth 1)
        for rootModule in diRoots {
            printModule(rootModule, depth: 1, visited: &visited)
        }
        
        print("")
        exit(0)
    }

    // MARK: - Output: Module Graph
    
    print("\n" + String(repeating: "=", count: 60))
    print("MODULE DEPENDENCY GRAPH")
    print(String(repeating: "=", count: 60))
    
    for moduleName in moduleGraph.allModuleNames.sorted() {
        let deps = moduleGraph.directDependencies(of: moduleName)
        if deps.isEmpty {
            print("\n  \(moduleName): (no dependencies)")
        } else {
            print("\n  \(moduleName):")
            for dep in deps.sorted() {
                print("    -> \(dep)")
            }
        }
    }

    // MARK: - Output: Requirements
    
    print("\n" + String(repeating: "=", count: 60))
    print("DEPENDENCY REQUIREMENTS")
    print(String(repeating: "=", count: 60))
    
    if allRequirements.isEmpty {
        print("\n  (No dependency requirements declared)")
    } else {
        allRequirements.keys.sorted().forEach { module in
            print("\n  \(module):")
            for dep in allRequirements[module]! {
                print("    - \(dep.type)\(dep.key.map { " (key: \($0))" } ?? "")")
            }
        }
    }
    
    // MARK: - Output: Input Requirements
    
    print("\n" + String(repeating: "=", count: 60))
    print("INPUT REQUIREMENTS")
    print(String(repeating: "=", count: 60))
    
    let modulesWithInputs = allInputRequirements.filter { !$0.value.isEmpty }
    if modulesWithInputs.isEmpty {
        print("\n  (No input requirements declared)")
    } else {
        modulesWithInputs.keys.sorted().forEach { module in
            print("\n  \(module):")
            for input in allInputRequirements[module]! {
                print("    - \(input.type)")
            }
        }
    }

    // MARK: - Output: Provisions
    
    print("\n" + String(repeating: "=", count: 60))
    print("PROVISIONS")
    print(String(repeating: "=", count: 60))
    
    if allProvisions.isEmpty {
        print("\n  (No provisions found)")
    } else {
        allProvisions.keys.sorted().forEach { module in
            print("\n  \(module):")
            for dep in allProvisions[module]! {
                print("    - \(dep.type)\(dep.key.map { " (key: \($0))" } ?? "")")
            }
        }
    }
    
    // MARK: - Output: Provided Inputs
    
    print("\n" + String(repeating: "=", count: 60))
    print("PROVIDED INPUTS")
    print(String(repeating: "=", count: 60))
    
    let allInputsFlat = allProvidedInputs.values.flatMap { $0 }
    if allInputsFlat.isEmpty {
        print("\n  (No provideInput calls found)")
    } else {
        for (module, inputs) in allProvidedInputs.sorted(by: { $0.key < $1.key }) {
            print("\n  \(module):")
            for input in inputs {
                let fileName = URL(fileURLWithPath: input.file).lastPathComponent
                print("    - \(input.type) @ \(fileName):\(input.line)")
            }
        }
    }
    
    // MARK: - Analysis: Dependencies
    
    print("\n" + String(repeating: "=", count: 60))
    print("ANALYSIS: DEPENDENCIES")
    print(String(repeating: "=", count: 60))
    
    // Determine the root module names
    let rootModuleNames: Set<String> = ["AppRoot", config.appName]
    
    var missingDependencies = 0
    for (module, requirements) in allRequirements where module != "AppRoot" && module != config.appName {
        // Find all paths from root to this module
        let paths = moduleGraph.allPathsToModule(module, rootModuleNames: rootModuleNames)
        
        // If no paths found, fall back to ancestor-based check
        guard !paths.isEmpty else {
            // Fallback: use old ancestor-based logic
            let ancestors = moduleGraph.ancestors(of: module)
            var availableProvisions: [Dependency] = []
            availableProvisions.append(contentsOf: allProvisions[module] ?? [])
            availableProvisions.append(contentsOf: allProvisions["AppRoot"] ?? [])
            availableProvisions.append(contentsOf: allProvisions[config.appName] ?? [])
            for ancestor in ancestors {
                availableProvisions.append(contentsOf: allProvisions[ancestor] ?? [])
            }
            
            for req in requirements {
                if !availableProvisions.contains(req) {
                    print("\n  ❌ Missing dependency in \(module):")
                    print("     \(req.type)\(req.key.map { " (key: \($0))" } ?? " (no key)")")
                    print("     No paths found from root to this module")
                    missingDependencies += 1
                }
            }
            continue
        }
        
        // Check each requirement against ALL paths
        for req in requirements {
            var failingPaths: [[String]] = []
            
            for path in paths {
                // Collect provisions available along this specific path
                // Path is ordered from root to target, e.g., ["AppShell", "ModuleA", "ModuleB", "ModuleZ"]
                var pathProvisions: [Dependency] = []
                
                // Add provisions from the module itself
                pathProvisions.append(contentsOf: allProvisions[module] ?? [])
                
                // Add provisions from each module in the path (these are the ancestors for this specific path)
                for pathModule in path {
                    pathProvisions.append(contentsOf: allProvisions[pathModule] ?? [])
                }
                
                // Also always include AppRoot and appName provisions
                pathProvisions.append(contentsOf: allProvisions["AppRoot"] ?? [])
                pathProvisions.append(contentsOf: allProvisions[config.appName] ?? [])
                
                // Check if requirement is satisfied on this path
                if !pathProvisions.contains(req) {
                    failingPaths.append(path)
                }
            }
            
            // Report if ANY path fails to satisfy this requirement
            if !failingPaths.isEmpty {
                print("\n  ❌ Missing dependency in \(module):")
                print("     \(req.type)\(req.key.map { " (key: \($0))" } ?? " (no key)")")
                
                // Check for same type with different keys across all paths
                var allPathProvisions: [Dependency] = []
                for path in paths {
                    for pathModule in path {
                        allPathProvisions.append(contentsOf: allProvisions[pathModule] ?? [])
                    }
                }
                allPathProvisions.append(contentsOf: allProvisions[module] ?? [])
                let sameTypeProvisions = allPathProvisions.filter { $0.type == req.type && $0.key != req.key }
                if !sameTypeProvisions.isEmpty {
                    let uniqueKeys = Set(sameTypeProvisions.map { $0.key ?? "(no key)" })
                    print("     ⚠️  Found \(req.type) registered with different key(s): \(uniqueKeys.sorted().joined(separator: ", "))")
                }
                
                print("     Failing path\(failingPaths.count > 1 ? "s" : ""):")
                for path in failingPaths {
                    print("       - AppRoot -> \(path.joined(separator: " -> "))")
                }
                
                if failingPaths.count < paths.count {
                    print("     ℹ️  (\(paths.count - failingPaths.count) of \(paths.count) paths satisfy this requirement)")
                }
                
                missingDependencies += 1
            }
        }
    }

    if missingDependencies == 0 {
        print("\n  ✅ All dependencies are satisfied on all paths.")
    }
    
    // MARK: - Analysis: Input Requirements
    
    print("\n" + String(repeating: "=", count: 60))
    print("ANALYSIS: INPUT REQUIREMENTS")
    print(String(repeating: "=", count: 60))
    
    var missingInputs = 0
    
    for (module, inputs) in allInputRequirements where !inputs.isEmpty {
        // Find all paths from root to this module
        let paths = moduleGraph.allPathsToModule(module, rootModuleNames: rootModuleNames)
        
        // If no paths found, fall back to ancestor-based check
        guard !paths.isEmpty else {
            let ancestors = moduleGraph.ancestors(of: module)
            var availableInputTypes = Set<String>()
            for input in allProvidedInputs["AppRoot"] ?? [] {
                availableInputTypes.insert(input.type)
            }
            for input in allProvidedInputs[config.appName] ?? [] {
                availableInputTypes.insert(input.type)
            }
            for ancestor in ancestors {
                for input in allProvidedInputs[ancestor] ?? [] {
                    availableInputTypes.insert(input.type)
                }
            }
            
            for input in inputs {
                if !availableInputTypes.contains(input.type) {
                    print("\n  ❌ Missing input for \(module):")
                    print("     \(input.type)")
                    print("     No paths found from root to this module")
                    missingInputs += 1
                }
            }
            continue
        }
        
        // Check each input requirement against ALL paths
        for input in inputs {
            var failingPaths: [[String]] = []
            
            for path in paths {
                // Collect provided inputs along this specific path
                // Inputs come from ancestors, NOT from the module itself
                var pathInputTypes = Set<String>()
                
                // Add inputs from each module in the path (ancestors)
                for pathModule in path {
                    for providedInput in allProvidedInputs[pathModule] ?? [] {
                        pathInputTypes.insert(providedInput.type)
                    }
                }
                
                // Also always include AppRoot and appName inputs
                for providedInput in allProvidedInputs["AppRoot"] ?? [] {
                    pathInputTypes.insert(providedInput.type)
                }
                for providedInput in allProvidedInputs[config.appName] ?? [] {
                    pathInputTypes.insert(providedInput.type)
                }
                
                // Check if input requirement is satisfied on this path
                if !pathInputTypes.contains(input.type) {
                    failingPaths.append(path)
                }
            }
            
            // Report if ANY path fails to satisfy this input requirement
            if !failingPaths.isEmpty {
                print("\n  ❌ Missing input for \(module):")
                print("     \(input.type)")
                print("     No provideInput(\(input.type).self, ...) found on failing path\(failingPaths.count > 1 ? "s" : ""):")
                for path in failingPaths {
                    print("       - AppRoot -> \(path.joined(separator: " -> "))")
                }
                
                if failingPaths.count < paths.count {
                    print("     ℹ️  (\(paths.count - failingPaths.count) of \(paths.count) paths satisfy this requirement)")
                }
                
                missingInputs += 1
            }
        }
    }
    
    if missingInputs == 0 && !modulesWithInputs.isEmpty {
        print("\n  ✅ All input requirements have matching provideInput calls on all paths.")
        print("     (Runtime validation will verify correct ordering)")
    } else if modulesWithInputs.isEmpty {
        print("\n  ℹ️  No modules declare input requirements.")
    }
    
    // MARK: - Summary
    
    print("\n" + String(repeating: "=", count: 60))
    print("SUMMARY")
    print(String(repeating: "=", count: 60))
    
    let totalIssues = missingDependencies + missingInputs
    if totalIssues == 0 {
        print("\n  ✅ All checks passed! All dependency paths are satisfied.")
    } else {
        print("\n  Found \(totalIssues) issue(s):")
        if missingDependencies > 0 {
            print("    - \(missingDependencies) missing dependenc\(missingDependencies == 1 ? "y" : "ies") (on one or more paths)")
        }
        if missingInputs > 0 {
            print("    - \(missingInputs) missing input\(missingInputs == 1 ? "" : "s") (on one or more paths)")
        }
        exit(1)
    }
    
    print("")
}

main()
