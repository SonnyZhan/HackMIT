import Foundation
import CoreData

// MARK: - Night Store
class NightStore: ObservableObject {
    private let persistenceController: PersistenceController
    private let context: NSManagedObjectContext
    
    init(persistenceController: PersistenceController = PersistenceController.shared) {
        self.persistenceController = persistenceController
        self.context = persistenceController.container.viewContext
    }
    
    // MARK: - Create Night
    func createNight(from night: Night) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let nightEntity = NightEntity(context: context)
                    nightEntity.id = night.id
                    nightEntity.date = night.date
                    nightEntity.sleepStartTime = night.sleepStartTime
                    nightEntity.sleepEndTime = night.sleepEndTime
                    nightEntity.totalSleepDuration = night.totalSleepDuration
                    nightEntity.sleepEfficiency = night.sleepEfficiency
                    nightEntity.awakeningCount = Int16(night.awakeningCount)
                    nightEntity.audioPlanUsed = night.audioPlanUsed
                    nightEntity.createdAt = night.createdAt
                    nightEntity.updatedAt = night.updatedAt
                    
                    // Add sleep stages
                    for stage in night.stages {
                        let stageEntity = SleepStageEntity(context: context)
                        stageEntity.id = stage.id
                        stageEntity.stageType = stage.stageType.rawValue
                        stageEntity.startTime = stage.startTime
                        stageEntity.endTime = stage.endTime
                        stageEntity.duration = stage.duration
                        stageEntity.createdAt = Date()
                        stageEntity.night = nightEntity
                    }
                    
                    // Add vitals
                    for vital in night.vitals {
                        let vitalEntity = VitalsEntity(context: context)
                        vitalEntity.id = vital.id
                        vitalEntity.timestamp = vital.timestamp
                        vitalEntity.heartRate = vital.heartRate ?? 0
                        vitalEntity.hrvSdnn = vital.hrvSdnn ?? 0
                        vitalEntity.respiratoryRate = vital.respiratoryRate ?? 0
                        vitalEntity.bloodOxygen = vital.bloodOxygen ?? 0
                        vitalEntity.createdAt = Date()
                        vitalEntity.night = nightEntity
                    }
                    
                    self.persistenceController.saveContext(context)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Fetch Nights
    func fetchNights(limit: Int = 100) async throws -> [Night] {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<NightEntity> = NightEntity.fetchRequest()
                    request.sortDescriptors = [NSSortDescriptor(keyPath: \NightEntity.date, ascending: false)]
                    request.fetchLimit = limit
                    
                    let nightEntities = try context.fetch(request)
                    let nights = nightEntities.map { self.convertToNight() }
                    
                    continuation.resume(returning: nights)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    func fetchNight(for date: Date) async throws -> Night? {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let calendar = Calendar.current
                    let startOfDay = calendar.startOfDay(for: date)
                    let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
                    
                    let request: NSFetchRequest<NightEntity> = NightEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "date >= %@ AND date < %@", startOfDay as NSDate, endOfDay as NSDate)
                    request.fetchLimit = 1
                    
                    let nightEntities = try context.fetch(request)
                    if let nightEntity = nightEntities.first {
                        let night = self.convertToNight(nightEntity)
                        continuation.resume(returning: night)
                    } else {
                        continuation.resume(returning: nil)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Update Night
    func updateNight(_ night: Night) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<NightEntity> = NightEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "id == %@", night.id)
                    request.fetchLimit = 1
                    
                    let nightEntities = try context.fetch(request)
                    if let nightEntity = nightEntities.first {
                        nightEntity.sleepStartTime = night.sleepStartTime
                        nightEntity.sleepEndTime = night.sleepEndTime
                        nightEntity.totalSleepDuration = night.totalSleepDuration
                        nightEntity.sleepEfficiency = night.sleepEfficiency
                        nightEntity.awakeningCount = Int16(night.awakeningCount)
                        nightEntity.audioPlanUsed = night.audioPlanUsed
                        nightEntity.updatedAt = Date()
                        
                        self.persistenceController.saveContext(context)
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: NightStoreError.nightNotFound)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Delete Night
    func deleteNight(_ night: Night) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<NightEntity> = NightEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "id == %@", night.id)
                    request.fetchLimit = 1
                    
                    let nightEntities = try context.fetch(request)
                    if let nightEntity = nightEntities.first {
                        context.delete(nightEntity)
                        self.persistenceController.saveContext(context)
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: NightStoreError.nightNotFound)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    private func convertToNight(_ entity: NightEntity) -> Night {
        let stages = entity.stages?.allObjects.compactMap {  as? SleepStageEntity }.map { stageEntity in
            SleepStage(
                id: stageEntity.id ?? UUID().uuidString,
                stageType: SleepStageType(rawValue: stageEntity.stageType ?? "awake") ?? .awake,
                startTime: stageEntity.startTime ?? Date(),
                endTime: stageEntity.endTime ?? Date()
            )
        } ?? []
        
        let vitals = entity.vitals?.allObjects.compactMap {  as? VitalsEntity }.map { vitalEntity in
            Vitals(
                id: vitalEntity.id ?? UUID().uuidString,
                timestamp: vitalEntity.timestamp ?? Date(),
                heartRate: vitalEntity.heartRate > 0 ? vitalEntity.heartRate : nil,
                hrvSdnn: vitalEntity.hrvSdnn > 0 ? vitalEntity.hrvSdnn : nil,
                respiratoryRate: vitalEntity.respiratoryRate > 0 ? vitalEntity.respiratoryRate : nil,
                bloodOxygen: vitalEntity.bloodOxygen > 0 ? vitalEntity.bloodOxygen : nil
            )
        } ?? []
        
        return Night(
            id: entity.id ?? UUID().uuidString,
            date: entity.date ?? Date(),
            sleepStartTime: entity.sleepStartTime,
            sleepEndTime: entity.sleepEndTime,
            totalSleepDuration: entity.totalSleepDuration,
            sleepEfficiency: entity.sleepEfficiency,
            awakeningCount: Int(entity.awakeningCount),
            stages: stages,
            vitals: vitals,
            audioPlanUsed: entity.audioPlanUsed,
            createdAt: entity.createdAt ?? Date(),
            updatedAt: entity.updatedAt
        )
    }
}

// MARK: - Night Store Errors
enum NightStoreError: Error, LocalizedError {
    case nightNotFound
    case invalidData
    case saveFailed
    
    var errorDescription: String? {
        switch self {
        case .nightNotFound:
            return "Night not found"
        case .invalidData:
            return "Invalid night data"
        case .saveFailed:
            return "Failed to save night data"
        }
    }
}
