@attached(member, names: arbitrary)
public macro DependencyRequirements() =
    #externalMacro(
        module: "DependencyContainerMacrosImplementation",
        type: "DependencyRequirementsMacro"
    )

@attached(member, names: arbitrary)
public macro DependencyRequirements(_ requirements: [Any]) =
    #externalMacro(
        module: "DependencyContainerMacrosImplementation",
        type: "DependencyRequirementsMacro"
    )

@attached(member, names: arbitrary)
public macro DependencyRequirements(_ requirements: [Any], inputs: [Any]) =
    #externalMacro(
        module: "DependencyContainerMacrosImplementation",
        type: "DependencyRequirementsMacro"
    )
