# @DependencyContainer Macro Usage Examples

## Basic Usage

### Before (Manual Resolution)

```swift
public enum MyModule {
    public static let requirements: [Requirement] = [
        Requirement(UserClient.self),
        Requirement(ContentClient.self)
    ]

    public static func register<T>(in container: DependencyContainer<T>) -> DependencyContainer<MyModule> {
        let moduleContainer: DependencyContainer<MyModule> = container.copy()
        moduleContainer.registerModule(requirements)
        return moduleContainer
    }
}

// In your code:
let userClient = container.resolve(UserClient.self)
let contentClient = container.resolve(ContentClient.self)
```

### After (With Macro)

```swift
@DependencyContainer
public enum MyModule {
    public static let requirements: [Requirement] = [
        Requirement(UserClient.self),
        Requirement(ContentClient.self)
    ]

    public static func register<T>(in container: DependencyContainer<T>) -> DependencyContainer<MyModule> {
        let moduleContainer: DependencyContainer<MyModule> = container.copy()
        moduleContainer.registerModule(requirements)
        return moduleContainer
    }
}

// The macro generates:
// extension DependencyContainer where Marker == MyModule {
//     var userClient: UserClient { resolve(UserClient.self) }
//     var contentClient: ContentClient { resolve(ContentClient.self) }
// }

// In your code:
let userClient = container.userClient  // ✅ Type-safe accessor
let contentClient = container.contentClient  // ✅ Type-safe accessor
```

## Keyed Dependencies

### Before (Manual Resolution)

```swift
extension DependencyContainer where Marker == MyModule {
    static let requirements: [Requirement] = [
        Requirement(AnalyticsClient.self, key: AnalyticsDependencyKey.amplitude),
        Requirement(AnalyticsClient.self, key: AnalyticsDependencyKey.statsig)
    ]
}

// In your code:
let amplitude = container.resolve(AnalyticsClient.self, key: AnalyticsDependencyKey.amplitude)
let statsig = container.resolve(AnalyticsClient.self, key: AnalyticsDependencyKey.statsig)
```

### After (With Macro)

```swift
@DependencyContainer
extension DependencyContainer where Marker == MyModule {
    static let requirements: [Requirement] = [
        Requirement(AnalyticsClient.self, key: AnalyticsDependencyKey.amplitude),
        Requirement(AnalyticsClient.self, key: AnalyticsDependencyKey.statsig)
    ]
}

// In your code:
let amplitude = container.amplitudeAnalyticsClient  // ✅ Type-safe accessor
let statsig = container.statsigAnalyticsClient  // ✅ Type-safe accessor
```

## Prefix Stripping

The macro automatically strips the identified prefix from type names:

```swift
@DependencyContainer
extension DependencyContainer where Marker == MyModule {
    static let requirements: [Requirement] = [
        Requirement(PrefixAnalyticsClient.self),
        Requirement(PrefixUserClient.self)
    ]
}

// Generated accessors:
container.analyticsClient  // Not PrefixAnalyticsClient
container.userClient  // Not PrefixUserClient
```

## Complete Example

```swift
// Define your module's dependencies
@DependencyContainer
extension DependencyContainer where Marker == AdultRoutineModule {
    static let requirements: [Requirement] = [
        Requirement(PrefixUserClient.self),
        Requirement(PrefixContentClient.self),
        Requirement(PrefixAnalyticsClient.self, key: AnalyticsDependencyKey.amplitude),
        Requirement(PrefixAnalyticsClient.self, key: AnalyticsDependencyKey.statsig)
    ]
}

// Use in your coordinator or view model
final class AdultRoutineCoordinator {
    private let container: DependencyContainer<AdultRoutineModule>

    init(container: DependencyContainer<AdultRoutineModule>) {
        self.container = container
    }

    func start() {
        // Use type-safe accessors - no more resolve() calls!
        let userClient = container.userClient
        let contentClient = container.contentClient
        let amplitude = container.amplitudeAnalyticsClient
        let statsig = container.statsigAnalyticsClient

        // Your logic here...
    }
}
```

## Benefits

1. **Type Safety**: Accessors are generated at compile-time
2. **Autocomplete**: IDEs provide full autocomplete for dependencies
3. **Refactoring**: Renaming types updates accessors automatically
4. **Readability**: `container.userClient` is clearer than `container.resolve(UserClient.self)`
5. **DRY**: Requirements are declared once, accessors generated automatically

## Naming Rules

| Type | Key | Generated Property Name |
|------|-----|------------------------|
| `UserClient` | none | `userClient` |
| `PrefixAnalyticsClient` | none | `analyticsClient` |
| `AnalyticsClient` | `.amplitude` | `amplitudeAnalyticsClient` |
| `PrefixAnalyticsClient` | `.statsig` | `statsigAnalyticsClient` |

## Error Handling

If you forget to add the `requirements` array:

```swift
@DependencyContainer
extension DependencyContainer where Marker == MyModule {
    // ❌ Error: @DependencyContainer requires a static 'requirements: [Requirement]' property
}
```

If there's a naming collision (rare), the compiler will catch it:

```swift
@DependencyContainer
extension DependencyContainer where Marker == MyModule {
    static let requirements: [Requirement] = [
        Requirement(Client.self),
        Requirement(Client.self, key: SomeKey.client)
    ]
    // ⚠️ Compiler error: Invalid redeclaration of 'client'
}
```
