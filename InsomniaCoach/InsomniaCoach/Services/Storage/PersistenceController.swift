import Foundation
import CoreData

// MARK: - Persistence Controller
class PersistenceController: ObservableObject {
    static let shared = PersistenceController()
    
    let container: NSPersistentContainer
    
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "InsomniaCoach")
        
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Core Data error: \\(error), \\(error.userInfo)")
            }
        }
        
        // Enable automatic merging of changes from parent context
        container.viewContext.automaticallyMergesChangesFromParent = true
        
        // Configure background context
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    // MARK: - Background Context
    var backgroundContext: NSManagedObjectContext {
        let context = container.newBackgroundContext()
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return context
    }
    
    // MARK: - Save Context
    func save() {
        let context = container.viewContext
        
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("Save error: \\(error)")
            }
        }
    }
    
    func saveContext(_ context: NSManagedObjectContext) {
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("Background save error: \\(error)")
            }
        }
    }
    
    // MARK: - Data Migration
    func migrateData() {
        // Add migration logic here if needed
        // For now, Core Data handles automatic migrations
    }
    
    // MARK: - Cleanup
    func cleanupOldData() {
        let context = backgroundContext
        
        context.perform {
            // Clean up old reports (older than 1 year)
            let oneYearAgo = Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? Date()
            
            let request: NSFetchRequest<NSFetchRequestResult> = Report.fetchRequest()
            request.predicate = NSPredicate(format: "createdAt < %@", oneYearAgo as NSDate)
            
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
            
            do {
                try context.execute(deleteRequest)
                self.saveContext(context)
            } catch {
                print("Cleanup error: \\(error)")
            }
        }
    }
}
