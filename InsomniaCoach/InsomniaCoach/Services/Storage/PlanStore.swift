import Foundation
import CoreData

// MARK: - Plan Store
class PlanStore: ObservableObject {
    private let persistenceController: PersistenceController
    private let context: NSManagedObjectContext
    
    init(persistenceController: PersistenceController = PersistenceController.shared) {
        self.persistenceController = persistenceController
        self.context = persistenceController.container.viewContext
    }
    
    // MARK: - Create Plan
    func createPlan(_ plan: Plan) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let planEntity = PlanEntity(context: context)
                    planEntity.id = plan.id
                    planEntity.name = plan.name
                    planEntity.provider = plan.provider
                    planEntity.isActive = plan.isActive
                    planEntity.createdAt = plan.createdAt
                    planEntity.expiresAt = plan.expiresAt
                    
                    // Add plan blocks
                    for block in plan.blocks {
                        let blockEntity = PlanBlockEntity(context: context)
                        blockEntity.id = block.id
                        blockEntity.blockType = block.blockType.rawValue
                        blockEntity.startMinute = Int16(block.startMinute)
                        blockEntity.endMinute = Int16(block.endMinute)
                        blockEntity.targetVolume = block.targetVolume
                        blockEntity.createdAt = block.createdAt
                        blockEntity.plan = planEntity
                    }
                    
                    self.persistenceController.saveContext(context)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Fetch Plans
    func fetchActivePlan() async throws -> Plan? {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<PlanEntity> = PlanEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "isActive == YES")
                    request.fetchLimit = 1
                    
                    let planEntities = try context.fetch(request)
                    if let planEntity = planEntities.first {
                        let plan = self.convertToPlan(planEntity)
                        continuation.resume(returning: plan)
                    } else {
                        continuation.resume(returning: nil)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    func fetchPlans(limit: Int = 50) async throws -> [Plan] {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<PlanEntity> = PlanEntity.fetchRequest()
                    request.sortDescriptors = [NSSortDescriptor(keyPath: \PlanEntity.createdAt, ascending: false)]
                    request.fetchLimit = limit
                    
                    let planEntities = try context.fetch(request)
                    let plans = planEntities.map { self.convertToPlan() }
                    
                    continuation.resume(returning: plans)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Update Plan
    func updatePlan(_ plan: Plan) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<PlanEntity> = PlanEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "id == %@", plan.id)
                    request.fetchLimit = 1
                    
                    let planEntities = try context.fetch(request)
                    if let planEntity = planEntities.first {
                        planEntity.name = plan.name
                        planEntity.provider = plan.provider
                        planEntity.isActive = plan.isActive
                        planEntity.expiresAt = plan.expiresAt
                        
                        // Update blocks
                        if let existingBlocks = planEntity.blocks?.allObjects as? [PlanBlockEntity] {
                            for block in existingBlocks {
                                context.delete(block)
                            }
                        }
                        
                        for block in plan.blocks {
                            let blockEntity = PlanBlockEntity(context: context)
                            blockEntity.id = block.id
                            blockEntity.blockType = block.blockType.rawValue
                            blockEntity.startMinute = Int16(block.startMinute)
                            blockEntity.endMinute = Int16(block.endMinute)
                            blockEntity.targetVolume = block.targetVolume
                            blockEntity.createdAt = block.createdAt
                            blockEntity.plan = planEntity
                        }
                        
                        self.persistenceController.saveContext(context)
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: PlanStoreError.planNotFound)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Delete Plan
    func deletePlan(_ plan: Plan) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<PlanEntity> = PlanEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "id == %@", plan.id)
                    request.fetchLimit = 1
                    
                    let planEntities = try context.fetch(request)
                    if let planEntity = planEntities.first {
                        context.delete(planEntity)
                        self.persistenceController.saveContext(context)
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: PlanStoreError.planNotFound)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Activate Plan
    func activatePlan(_ plan: Plan) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    // Deactivate all other plans
                    let deactivateRequest: NSFetchRequest<PlanEntity> = PlanEntity.fetchRequest()
                    deactivateRequest.predicate = NSPredicate(format: "isActive == YES")
                    
                    let activePlans = try context.fetch(deactivateRequest)
                    for activePlan in activePlans {
                        activePlan.isActive = false
                    }
                    
                    // Activate the selected plan
                    let request: NSFetchRequest<PlanEntity> = PlanEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "id == %@", plan.id)
                    request.fetchLimit = 1
                    
                    let planEntities = try context.fetch(request)
                    if let planEntity = planEntities.first {
                        planEntity.isActive = true
                        self.persistenceController.saveContext(context)
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: PlanStoreError.planNotFound)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Cleanup Expired Plans
    func cleanupExpiredPlans() async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let now = Date()
                    let request: NSFetchRequest<PlanEntity> = PlanEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "expiresAt != nil AND expiresAt < %@", now as NSDate)
                    
                    let expiredPlans = try context.fetch(request)
                    for plan in expiredPlans {
                        context.delete(plan)
                    }
                    
                    self.persistenceController.saveContext(context)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    private func convertToPlan(_ entity: PlanEntity) -> Plan {
        let blocks = entity.blocks?.allObjects.compactMap {  as? PlanBlockEntity }.map { blockEntity in
            PlanBlock(
                id: blockEntity.id ?? UUID().uuidString,
                blockType: PlanBlockType(rawValue: blockEntity.blockType ?? "steady") ?? .steady,
                startMinute: Int(blockEntity.startMinute),
                endMinute: Int(blockEntity.endMinute),
                targetVolume: blockEntity.targetVolume,
                audioLoopId: nil, // This would need to be linked to AudioLoop entity
                createdAt: blockEntity.createdAt ?? Date()
            )
        } ?? []
        
        return Plan(
            id: entity.id ?? UUID().uuidString,
            name: entity.name,
            provider: entity.provider ?? "unknown",
            isActive: entity.isActive,
            createdAt: entity.createdAt ?? Date(),
            expiresAt: entity.expiresAt,
            blocks: blocks
        )
    }
}

// MARK: - Plan Store Errors
enum PlanStoreError: Error, LocalizedError {
    case planNotFound
    case invalidData
    case saveFailed
    
    var errorDescription: String? {
        switch self {
        case .planNotFound:
            return "Plan not found"
        case .invalidData:
            return "Invalid plan data"
        case .saveFailed:
            return "Failed to save plan data"
        }
    }
}
