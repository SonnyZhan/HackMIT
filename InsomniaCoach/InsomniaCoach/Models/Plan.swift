import Foundation

// MARK: - Adaptive Music Block Types
enum AdaptiveMusicType: String, CaseIterable, Codable {
    case windDown = "wind-down"           // Pre-sleep preparation
    case deepSleep = "deep-sleep"         // For deep sleep stages
    case lightSleep = "light-sleep"       // For light/core sleep stages
    case remSleep = "rem-sleep"          // For REM sleep stages
    case awake = "awake"                 // For brief awakenings
    case sunrise = "sunrise"             // Gentle wake-up
}

// MARK: - Frequency Range for Binaural Beats
struct FrequencyRange: Codable {
    let low: Double    // Lower frequency bound
    let high: Double   // Upper frequency bound
    let target: Double // Target frequency for binaural beats
    
    init(low: Double, high: Double, target: Double) {
        self.low = low
        self.high = high
        self.target = target
    }
}

// MARK: - Adaptive Music Block Model
struct AdaptiveMusicBlock: Codable, Identifiable {
    let id: String
    let musicType: AdaptiveMusicType
    let targetSleepStage: SleepStageType
    let startMinute: Int
    let endMinute: Int
    let targetVolume: Double
    let frequencyRange: FrequencyRange
    let binauralBeatFreq: Double?        // Hz for binaural beats
    let audioLoopId: String?
    let llmPrompt: String                // The prompt used to generate this music
    let createdAt: Date
    
    init(id: String = UUID().uuidString, musicType: AdaptiveMusicType, targetSleepStage: SleepStageType, startMinute: Int, endMinute: Int, targetVolume: Double = 0.5, frequencyRange: FrequencyRange, binauralBeatFreq: Double? = nil, audioLoopId: String? = nil, llmPrompt: String, createdAt: Date = Date()) {
        self.id = id
        self.musicType = musicType
        self.targetSleepStage = targetSleepStage
        self.startMinute = startMinute
        self.endMinute = endMinute
        self.targetVolume = targetVolume
        self.frequencyRange = frequencyRange
        self.binauralBeatFreq = binauralBeatFreq
        self.audioLoopId = audioLoopId
        self.llmPrompt = llmPrompt
        self.createdAt = createdAt
    }
    
    // Computed properties
    var duration: Int {
        return endMinute - startMinute
    }
    
    var durationInSeconds: TimeInterval {
        return TimeInterval(duration * 60)
    }
    
    var isBinauralBeat: Bool {
        return binauralBeatFreq != nil
    }
}

// MARK: - Adaptive Plan Model
struct AdaptivePlan: Codable, Identifiable {
    let id: String
    let name: String?
    let provider: String
    let isActive: Bool
    let createdAt: Date
    let expiresAt: Date?
    let blocks: [AdaptiveMusicBlock]
    let sleepAnalysisData: String        // JSON string of sleep data sent to LLM
    let llmModel: String                 // Which LLM model was used
    let generationPrompt: String         // The main prompt used for generation
    
    init(id: String = UUID().uuidString, name: String? = nil, provider: String, isActive: Bool = false, createdAt: Date = Date(), expiresAt: Date? = nil, blocks: [AdaptiveMusicBlock] = [], sleepAnalysisData: String = "", llmModel: String = "gpt-4", generationPrompt: String = "") {
        self.id = id
        self.name = name
        self.provider = provider
        self.isActive = isActive
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.blocks = blocks
        self.sleepAnalysisData = sleepAnalysisData
        self.llmModel = llmModel
        self.generationPrompt = generationPrompt
    }
    
    // Computed properties
    var totalDuration: Int {
        return blocks.map { .duration }.reduce(0, +)
    }
    
    var totalDurationInHours: Double {
        return Double(totalDuration) / 60.0
    }
    
    var isExpired: Bool {
        guard let expiresAt = expiresAt else { return false }
        return Date() > expiresAt
    }
    
    // Helper methods
    func blockForMinute(_ minute: Int) -> AdaptiveMusicBlock? {
        return blocks.first { minute >= .startMinute && minute < .endMinute }
    }
    
    func blocksForSleepStage(_ stage: SleepStageType) -> [AdaptiveMusicBlock] {
        return blocks.filter { .targetSleepStage == stage }
    }
    
    func blocksWithBinauralBeats() -> [AdaptiveMusicBlock] {
        return blocks.filter { .isBinauralBeat }
    }
}

// MARK: - Audio Loop Model (Updated for Adaptive Music)
struct AdaptiveAudioLoop: Codable, Identifiable {
    let id: String
    let name: String
    let musicType: AdaptiveMusicType
    let targetSleepStage: SleepStageType
    let duration: TimeInterval
    let filePath: String
    let fileSize: Int?
    let isCached: Bool
    let frequencyRange: FrequencyRange
    let binauralBeatFreq: Double?
    let llmPrompt: String
    let createdAt: Date
    
    init(id: String = UUID().uuidString, name: String, musicType: AdaptiveMusicType, targetSleepStage: SleepStageType, duration: TimeInterval, filePath: String, fileSize: Int? = nil, isCached: Bool = false, frequencyRange: FrequencyRange, binauralBeatFreq: Double? = nil, llmPrompt: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.musicType = musicType
        self.targetSleepStage = targetSleepStage
        self.duration = duration
        self.filePath = filePath
        self.fileSize = fileSize
        self.isCached = isCached
        self.frequencyRange = frequencyRange
        self.binauralBeatFreq = binauralBeatFreq
        self.llmPrompt = llmPrompt
        self.createdAt = createdAt
    }
    
    // Computed properties
    var fileURL: URL {
        return URL(fileURLWithPath: filePath)
    }
    
    var fileSizeInMB: Double? {
        guard let fileSize = fileSize else { return nil }
        return Double(fileSize) / (1024 * 1024)
    }
    
    var isBinauralBeat: Bool {
        return binauralBeatFreq != nil
    }
}

// MARK: - Mock Data Examples
/*
 Example Adaptive Plan Data:
 
 AdaptivePlan(
     id: "plan_adaptive_2024_01_15",
     name: "AI-Generated Sleep Plan",
     provider: "suno",
     isActive: true,
     createdAt: "2024-01-15T20:00:00Z",
     expiresAt: "2024-01-16T08:00:00Z",
     sleepAnalysisData: "{\"recentSleepPatterns\":{\"avgDeepSleep\":\"1h45m\",\"avgRemSleep\":\"1h20m\",\"avgCoreSleep\":\"3h30m\",\"sleepEfficiency\":0.82,\"awakeningCount\":2.1},\"currentVitals\":{\"avgHeartRate\":56,\"avgHRV\":48,\"stressLevel\":\"low\"},\"preferences\":{\"musicStyle\":\"ambient\",\"binauralBeats\":true}}",
     llmModel: "gpt-4",
     generationPrompt: "Generate adaptive sleep music based on user's sleep patterns. Focus on binaural beats for deep sleep (0.5-4Hz delta waves) and gentle ambient for light sleep (8-12Hz alpha waves).",
     blocks: [
         AdaptiveMusicBlock(
             musicType: .windDown,
             targetSleepStage: .inBed,
             startMinute: 0,
             endMinute: 20,
             targetVolume: 0.6,
             frequencyRange: FrequencyRange(low: 8.0, high: 12.0, target: 10.0),
             binauralBeatFreq: 10.0,
             llmPrompt: "Create 20-minute wind-down music with 10Hz alpha waves to prepare for sleep"
         ),
         AdaptiveMusicBlock(
             musicType: .deepSleep,
             targetSleepStage: .asleepDeep,
             startMinute: 20,
             endMinute: 120,
             targetVolume: 0.3,
             frequencyRange: FrequencyRange(low: 0.5, high: 4.0, target: 2.0),
             binauralBeatFreq: 2.0,
             llmPrompt: "Generate deep sleep music with 2Hz delta waves for maximum deep sleep enhancement"
         ),
         AdaptiveMusicBlock(
             musicType: .lightSleep,
             targetSleepStage: .asleepCore,
             startMinute: 120,
             endMinute: 200,
             targetVolume: 0.4,
             frequencyRange: FrequencyRange(low: 4.0, high: 8.0, target: 6.0),
             binauralBeatFreq: 6.0,
             llmPrompt: "Create light sleep music with 6Hz theta waves for core sleep stages"
         ),
         AdaptiveMusicBlock(
             musicType: .remSleep,
             targetSleepStage: .asleepREM,
             startMinute: 200,
             endMinute: 220,
             targetVolume: 0.35,
             frequencyRange: FrequencyRange(low: 8.0, high: 12.0, target: 10.0),
             binauralBeatFreq: 10.0,
             llmPrompt: "Generate REM sleep music with 10Hz alpha waves to support dreaming"
         ),
         AdaptiveMusicBlock(
             musicType: .sunrise,
             targetSleepStage: .awake,
             startMinute: 400,
             endMinute: 430,
             targetVolume: 0.5,
             frequencyRange: FrequencyRange(low: 12.0, high: 20.0, target: 16.0),
             binauralBeatFreq: 16.0,
             llmPrompt: "Create gentle wake-up music with 16Hz beta waves for natural awakening"
         )
     ]
 )
 
 This adaptive plan provides:
 - 20 minutes of wind-down (10Hz alpha waves)
 - 100 minutes of deep sleep music (2Hz delta waves)
 - 80 minutes of light sleep music (6Hz theta waves)
 - 20 minutes of REM sleep music (10Hz alpha waves)
 - 30 minutes of sunrise music (16Hz beta waves)
 - Total duration: 7 hours 10 minutes
 - Each block targets specific sleep stages with research-backed frequencies
 - LLM-generated based on user's actual sleep patterns
 
 Example Adaptive AudioLoop Data:
 
 AdaptiveAudioLoop(
     id: "loop_deep_sleep_delta_01",
     name: "Deep Sleep Delta Waves",
     musicType: .deepSleep,
     targetSleepStage: .asleepDeep,
     duration: 3600, // 60 minutes
     filePath: "/Application Support/AudioLoops/deep_sleep_delta_01.mp3",
     fileSize: 31457280, // 30 MB
     isCached: true,
     frequencyRange: FrequencyRange(low: 0.5, high: 4.0, target: 2.0),
     binauralBeatFreq: 2.0,
     llmPrompt: "Generate deep sleep music with 2Hz delta waves for maximum deep sleep enhancement",
     createdAt: "2024-01-15T19:30:00Z"
 )
 
 AdaptiveAudioLoop(
     id: "loop_light_sleep_theta_01",
     name: "Light Sleep Theta Waves",
     musicType: .lightSleep,
     targetSleepStage: .asleepCore,
     duration: 2400, // 40 minutes
     filePath: "/Application Support/AudioLoops/light_sleep_theta_01.mp3",
     fileSize: 20971520, // 20 MB
     isCached: true,
     frequencyRange: FrequencyRange(low: 4.0, high: 8.0, target: 6.0),
     binauralBeatFreq: 6.0,
     llmPrompt: "Create light sleep music with 6Hz theta waves for core sleep stages",
     createdAt: "2024-01-15T19:35:00Z"
 )
 */
