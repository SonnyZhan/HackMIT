import Foundation

// MARK: - Sleep Report Categories
enum SleepCategory: String, CaseIterable, Codable {
    case goodSleep = "goodSleep"
    case frequentAwakenings = "frequentAwakenings"
    case shortSleep = "shortSleep"
    case longSleep = "longSleep"
    case restlessSleep = "restlessSleep"
    case deepSleepDeficit = "deepSleepDeficit"
    case remSleepDeficit = "remSleepDeficit"
    case sleepLatency = "sleepLatency"
    case earlyAwakening = "earlyAwakening"
    case irregularSchedule = "irregularSchedule"
}

// MARK: - Suggestion Types
enum SuggestionType: String, CaseIterable, Codable {
    case nutrition = "nutrition"
    case exercise = "exercise"
    case environment = "environment"
    case routine = "routine"
    case relaxation = "relaxation"
    case technology = "technology"
    case sleepHygiene = "sleepHygiene"
}

// MARK: - Suggestion Model
struct Suggestion: Codable, Identifiable {
    let id: String
    let type: SuggestionType
    let title: String
    let items: [String]
    let description: String?
    let priority: Int // 1-5, higher is more important
    let createdAt: Date
    
    init(id: String = UUID().uuidString, type: SuggestionType, title: String, items: [String], description: String? = nil, priority: Int = 3, createdAt: Date = Date()) {
        self.id = id
        self.type = type
        self.title = title
        self.items = items
        self.description = description
        self.priority = priority
        self.createdAt = createdAt
    }
}

// MARK: - Report Model
struct Report: Codable, Identifiable {
    let id: String
    let content: String // Markdown content
    let categories: [SleepCategory]
    let suggestions: [Suggestion]
    let generatedAt: Date
    let createdAt: Date
    
    init(id: String = UUID().uuidString, content: String, categories: [SleepCategory] = [], suggestions: [Suggestion] = [], generatedAt: Date = Date(), createdAt: Date = Date()) {
        self.id = id
        self.content = content
        self.categories = categories
        self.suggestions = suggestions
        self.generatedAt = generatedAt
        self.createdAt = createdAt
    }
    
    // Computed properties
    var hasHighPrioritySuggestions: Bool {
        return suggestions.contains { .priority >= 4 }
    }
    
    var nutritionSuggestions: [Suggestion] {
        return suggestions.filter { .type == .nutrition }
    }
    
    var environmentSuggestions: [Suggestion] {
        return suggestions.filter { .type == .environment }
    }
    
    var routineSuggestions: [Suggestion] {
        return suggestions.filter { .type == .routine }
    }
    
    // Helper methods
    func suggestionsByType(_ type: SuggestionType) -> [Suggestion] {
        return suggestions.filter { .type == type }
    }
    
    func suggestionsByPriority(_ priority: Int) -> [Suggestion] {
        return suggestions.filter { .priority == priority }
    }
    
    func hasCategory(_ category: SleepCategory) -> Bool {
        return categories.contains(category)
    }
}

// MARK: - User Preferences Model
struct UserPreferences: Codable {
    let preferredSleepDuration: TimeInterval?
    let bedtime: Date?
    let wakeTime: Date?
    let audioVolume: Double
    let enableNotifications: Bool
    let notificationTime: Date?
    let preferredMusicStyle: String?
    let enableBackgroundProcessing: Bool
    let dataRetentionDays: Int
    let createdAt: Date
    let updatedAt: Date
    
    init(preferredSleepDuration: TimeInterval? = nil, bedtime: Date? = nil, wakeTime: Date? = nil, audioVolume: Double = 0.5, enableNotifications: Bool = true, notificationTime: Date? = nil, preferredMusicStyle: String? = nil, enableBackgroundProcessing: Bool = true, dataRetentionDays: Int = 365, createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.preferredSleepDuration = preferredSleepDuration
        self.bedtime = bedtime
        self.wakeTime = wakeTime
        self.audioVolume = audioVolume
        self.enableNotifications = enableNotifications
        self.notificationTime = notificationTime
        self.preferredMusicStyle = preferredMusicStyle
        self.enableBackgroundProcessing = enableBackgroundProcessing
        self.dataRetentionDays = dataRetentionDays
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

// MARK: - User Model
struct User: Codable, Identifiable {
    let id: String
    let appleID: String?
    let createdAt: Date
    let lastActiveAt: Date?
    let preferences: UserPreferences
    
    init(id: String = UUID().uuidString, appleID: String? = nil, createdAt: Date = Date(), lastActiveAt: Date? = nil, preferences: UserPreferences = UserPreferences()) {
        self.id = id
        self.appleID = appleID
        self.createdAt = createdAt
        self.lastActiveAt = lastActiveAt
        self.preferences = preferences
    }
}

// MARK: - Mock Data Examples
/*
 Example Report Data:
 
 Report(
     id: "report_2024_01_16",
     content: "# Sleep Report - January 16, 2024\n\n## Last Night's Sleep\n\nYou had a **good night's sleep** with 7 hours and 45 minutes of total sleep time. Your sleep efficiency was 85%, which is excellent!\n\n### Sleep Stages Breakdown\n- **Deep Sleep**: 2 hours 15 minutes (29%)\n- **REM Sleep**: 1 hour 30 minutes (19%)\n- **Light Sleep**: 3 hours 45 minutes (48%)\n- **Awake Time**: 10 minutes (2%)\n\n### Key Insights\n- You fell asleep quickly with minimal sleep latency\n- Deep sleep was well-distributed throughout the night\n- Only 2 brief awakenings, which is normal\n- Heart rate variability was stable, indicating good recovery\n\n### Recommendations\nBased on your sleep pattern, here are some suggestions to maintain this quality sleep:\n\n1. **Keep your current bedtime routine** - it's working well\n2. **Consider reducing screen time** 1 hour before bed\n3. **Maintain your room temperature** around 68F\n\n## Tomorrow's Plan\n\nYour music plan for tonight will focus on maintaining this excellent sleep quality with gentle ocean waves and forest sounds.",
     categories: [.goodSleep],
     suggestions: [
         Suggestion(
             id: "suggestion_001",
             type: .routine,
             title: "Maintain Current Bedtime Routine",
             items: ["Keep bedtime at 11:30 PM", "Continue 30-minute wind-down period", "Avoid screens 1 hour before bed"],
             description: "Your current routine is working well for sleep quality",
             priority: 4
         ),
         Suggestion(
             id: "suggestion_002",
             type: .environment,
             title: "Optimize Sleep Environment",
             items: ["Keep room temperature at 68F", "Use blackout curtains", "Consider white noise machine"],
             description: "Your environment is already well-optimized",
             priority: 3
         ),
         Suggestion(
             id: "suggestion_003",
             type: .nutrition,
             title: "Evening Nutrition",
             items: ["Avoid caffeine after 2 PM", "Light dinner 3 hours before bed", "Consider chamomile tea"],
             description: "Good nutrition supports better sleep",
             priority: 2
         )
     ],
     generatedAt: "2024-01-16T07:30:00Z",
     createdAt: "2024-01-16T07:30:00Z"
 )
 
 Example User Data:
 
 User(
     id: "user_12345",
     appleID: "user@example.com",
     createdAt: "2024-01-01T00:00:00Z",
     lastActiveAt: "2024-01-16T07:30:00Z",
     preferences: UserPreferences(
         preferredSleepDuration: 28800, // 8 hours
         bedtime: Calendar.current.date(from: DateComponents(hour: 23, minute: 30)),
         wakeTime: Calendar.current.date(from: DateComponents(hour: 7, minute: 30)),
         audioVolume: 0.5,
         enableNotifications: true,
         notificationTime: Calendar.current.date(from: DateComponents(hour: 7, minute: 0)),
         preferredMusicStyle: "ambient",
         enableBackgroundProcessing: true,
         dataRetentionDays: 365,
         createdAt: "2024-01-01T00:00:00Z",
         updatedAt: "2024-01-16T07:30:00Z"
     )
 )
 
 Example Suggestion Data:
 
 Suggestion(
     id: "suggestion_001",
     type: .sleepHygiene,
     title: "Improve Sleep Hygiene",
     items: [
         "Keep consistent sleep schedule",
         "Create relaxing bedtime routine",
         "Avoid large meals before bed",
         "Limit caffeine intake",
         "Exercise regularly but not before bed"
     ],
     description: "Good sleep hygiene practices can significantly improve sleep quality",
     priority: 5
 )
 
 Suggestion(
     id: "suggestion_002",
     type: .environment,
     title: "Optimize Bedroom Environment",
     items: [
         "Keep room cool (65-68F)",
         "Use blackout curtains",
         "Remove electronic devices",
         "Consider white noise machine",
         "Keep room quiet and dark"
     ],
     description: "Your bedroom environment plays a crucial role in sleep quality",
     priority: 4
 )
 
 Suggestion(
     id: "suggestion_003",
     type: .nutrition,
     title: "Sleep-Friendly Nutrition",
     items: [
         "Avoid caffeine after 2 PM",
         "Limit alcohol consumption",
         "Eat light dinner 3 hours before bed",
         "Consider magnesium-rich foods",
         "Stay hydrated but limit fluids before bed"
     ],
     description: "What you eat and drink can affect your sleep",
     priority: 3
 )
 */
