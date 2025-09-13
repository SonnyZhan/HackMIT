import Foundation

// MARK: - Sleep Stage Types / categories of sleep
enum SleepStageType: String, CaseIterable, Codable {
    case asleepCore = "asleepCore" //light sleep
    case asleepDeep = "asleepDeep" //deep sleep
    case asleepREM = "asleepREM" //REM sleep
    case awake = "awake" //awake
    case inBed = "inBed" //in bed
}

// MARK: - Sleep Stage Model
// e.g., "Deep sleep from 11:30 PM to 12:15 AM"
// whole sleep night segment with type
struct SleepStage: Codable, Identifiable {
    let id: String
    let stageType: SleepStageType
    let startTime: Date
    let endTime: Date
    let duration: TimeInterval
    
    init(id: String = UUID().uuidString, stageType: SleepStageType, startTime: Date, endTime: Date) {
        self.id = id
        self.stageType = stageType
        self.startTime = startTime
        self.endTime = endTime
        self.duration = endTime.timeIntervalSince(startTime)
    }
}

// MARK: - Vitals Model
// Stores physiological data collected during sleep
struct Vitals: Codable, Identifiable {
    let id: String
    let timestamp: Date
    let heartRate: Double?
    let hrvSdnn: Double?
    let respiratoryRate: Double?
    let bloodOxygen: Double?
    
    init(id: String = UUID().uuidString, timestamp: Date, heartRate: Double? = nil, hrvSdnn: Double? = nil, respiratoryRate: Double? = nil, bloodOxygen: Double? = nil) {
        self.id = id
        self.timestamp = timestamp
        self.heartRate = heartRate
        self.hrvSdnn = hrvSdnn
        self.respiratoryRate = respiratoryRate
        self.bloodOxygen = bloodOxygen
    }
}

// MARK: - Night Model
// Represents one complete night of sleep with all associated data
struct Night: Codable, Identifiable {
    let id: String
    let date: Date
    let sleepStartTime: Date?
    let sleepEndTime: Date?
    let totalSleepDuration: TimeInterval
    let sleepEfficiency: Double
    let awakeningCount: Int
    let stages: [SleepStage]
    let vitals: [Vitals]
    let audioPlanUsed: String?
    let createdAt: Date
    let updatedAt: Date?
    
    init(id: String = UUID().uuidString, date: Date, sleepStartTime: Date? = nil, sleepEndTime: Date? = nil, totalSleepDuration: TimeInterval = 0, sleepEfficiency: Double = 0, awakeningCount: Int = 0, stages: [SleepStage] = [], vitals: [Vitals] = [], audioPlanUsed: String? = nil, createdAt: Date = Date(), updatedAt: Date? = nil) {
        self.id = id
        self.date = date
        self.sleepStartTime = sleepStartTime
        self.sleepEndTime = sleepEndTime
        self.totalSleepDuration = totalSleepDuration
        self.sleepEfficiency = sleepEfficiency
        self.awakeningCount = awakeningCount
        self.stages = stages
        self.vitals = vitals
        self.audioPlanUsed = audioPlanUsed
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // Computed properties for easy access
    var deepSleepDuration: TimeInterval {
        stages.filter { .stageType == .asleepDeep }.reduce(0) {  + .duration }
    }
    
    var remSleepDuration: TimeInterval {
        stages.filter { .stageType == .asleepREM }.reduce(0) {  + .duration }
    }
    
    var coreSleepDuration: TimeInterval {
        stages.filter { .stageType == .asleepCore }.reduce(0) {  + .duration }
    }
    
    var awakeDuration: TimeInterval {
        stages.filter { .stageType == .awake }.reduce(0) {  + .duration }
    }
    
    // Helper methods
    var sleepLatency: TimeInterval? {
        guard let sleepStart = sleepStartTime,
              let firstSleepStage = stages.filter({ .stageType != .inBed }).first else {
            return nil
        }
        return firstSleepStage.startTime.timeIntervalSince(sleepStart)
    }
    
    var averageHeartRate: Double? {
        let heartRates = vitals.compactMap { .heartRate }
        guard !heartRates.isEmpty else { return nil }
        return heartRates.reduce(0, +) / Double(heartRates.count)
    }
    
    var averageHRV: Double? {
        let hrvValues = vitals.compactMap { .hrvSdnn }
        guard !hrvValues.isEmpty else { return nil }
        return hrvValues.reduce(0, +) / Double(hrvValues.count)
    }
}

// MARK: - Mock Data Examples
/*
 Example Night Data:
 
 Night(
     id: "night_2024_01_15",
     date: Calendar.current.date(from: DateComponents(year: 2024, month: 1, day: 15))!,
     sleepStartTime: Calendar.current.date(from: DateComponents(year: 2024, month: 1, day: 15, hour: 23, minute: 30)),
     sleepEndTime: Calendar.current.date(from: DateComponents(year: 2024, month: 1, day: 16, hour: 7, minute: 15)),
     totalSleepDuration: 27900, // 7 hours 45 minutes
     sleepEfficiency: 0.85,
     awakeningCount: 2,
     stages: [
         SleepStage(stageType: .inBed, startTime: "2024-01-15T23:30:00Z", endTime: "2024-01-15T23:45:00Z"),
         SleepStage(stageType: .asleepCore, startTime: "2024-01-15T23:45:00Z", endTime: "2024-01-16T00:30:00Z"),
         SleepStage(stageType: .asleepDeep, startTime: "2024-01-16T00:30:00Z", endTime: "2024-01-16T02:15:00Z"),
         SleepStage(stageType: .asleepREM, startTime: "2024-01-16T02:15:00Z", endTime: "2024-01-16T02:45:00Z"),
         SleepStage(stageType: .awake, startTime: "2024-01-16T02:45:00Z", endTime: "2024-01-16T02:50:00Z"),
         SleepStage(stageType: .asleepCore, startTime: "2024-01-16T02:50:00Z", endTime: "2024-01-16T04:00:00Z"),
         SleepStage(stageType: .asleepDeep, startTime: "2024-01-16T04:00:00Z", endTime: "2024-01-16T05:30:00Z"),
         SleepStage(stageType: .asleepREM, startTime: "2024-01-16T05:30:00Z", endTime: "2024-01-16T06:15:00Z"),
         SleepStage(stageType: .awake, startTime: "2024-01-16T06:15:00Z", endTime: "2024-01-16T06:20:00Z"),
         SleepStage(stageType: .asleepCore, startTime: "2024-01-16T06:20:00Z", endTime: "2024-01-16T07:15:00Z")
     ],
     vitals: [
         Vitals(timestamp: "2024-01-16T00:00:00Z", heartRate: 58, hrvSdnn: 45, respiratoryRate: 13.2, bloodOxygen: 97),
         Vitals(timestamp: "2024-01-16T01:00:00Z", heartRate: 55, hrvSdnn: 52, respiratoryRate: 12.8, bloodOxygen: 98),
         Vitals(timestamp: "2024-01-16T02:00:00Z", heartRate: 52, hrvSdnn: 48, respiratoryRate: 13.0, bloodOxygen: 97),
         Vitals(timestamp: "2024-01-16T03:00:00Z", heartRate: 56, hrvSdnn: 50, respiratoryRate: 13.5, bloodOxygen: 98),
         Vitals(timestamp: "2024-01-16T04:00:00Z", heartRate: 54, hrvSdnn: 47, respiratoryRate: 12.9, bloodOxygen: 97),
         Vitals(timestamp: "2024-01-16T05:00:00Z", heartRate: 57, hrvSdnn: 49, respiratoryRate: 13.1, bloodOxygen: 98),
         Vitals(timestamp: "2024-01-16T06:00:00Z", heartRate: 60, hrvSdnn: 44, respiratoryRate: 13.8, bloodOxygen: 97)
     ],
     audioPlanUsed: "plan_adaptive_2024_01_15",
     createdAt: "2024-01-16T07:30:00Z",
     updatedAt: "2024-01-16T07:30:00Z"
 )
 
 This represents a typical night with:
 - 7h 45m total sleep
 - 85% sleep efficiency
 - 2 awakenings
 - Good distribution of sleep stages
 - Heart rate ranging from 52-60 BPM
 - HRV around 45-52 ms
 - Respiratory rate 12.8-13.8 breaths/min
 - Blood oxygen 97-98%
 */
