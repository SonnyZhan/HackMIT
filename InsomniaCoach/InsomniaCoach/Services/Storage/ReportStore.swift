import Foundation
import CoreData

// MARK: - Report Store
class ReportStore: ObservableObject {
    private let persistenceController: PersistenceController
    private let context: NSManagedObjectContext
    
    init(persistenceController: PersistenceController = PersistenceController.shared) {
        self.persistenceController = persistenceController
        self.context = persistenceController.container.viewContext
    }
    
    // MARK: - Create Report
    func createReport(_ report: Report, for nightId: String) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    // Find the night entity
                    let nightRequest: NSFetchRequest<NightEntity> = NightEntity.fetchRequest()
                    nightRequest.predicate = NSPredicate(format: "id == %@", nightId)
                    nightRequest.fetchLimit = 1
                    
                    let nightEntities = try context.fetch(nightRequest)
                    guard let nightEntity = nightEntities.first else {
                        continuation.resume(throwing: ReportStoreError.nightNotFound)
                        return
                    }
                    
                    let reportEntity = ReportEntity(context: context)
                    reportEntity.id = report.id
                    reportEntity.content = report.content
                    reportEntity.categories = try? JSONEncoder().encode(report.categories)
                    reportEntity.suggestions = try? JSONEncoder().encode(report.suggestions)
                    reportEntity.generatedAt = report.generatedAt
                    reportEntity.createdAt = report.createdAt
                    reportEntity.night = nightEntity
                    
                    self.persistenceController.saveContext(context)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Fetch Reports
    func fetchReport(for nightId: String) async throws -> Report? {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<ReportEntity> = ReportEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "night.id == %@", nightId)
                    request.fetchLimit = 1
                    
                    let reportEntities = try context.fetch(request)
                    if let reportEntity = reportEntities.first {
                        let report = self.convertToReport(reportEntity)
                        continuation.resume(returning: report)
                    } else {
                        continuation.resume(returning: nil)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    func fetchReports(limit: Int = 100) async throws -> [Report] {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<ReportEntity> = ReportEntity.fetchRequest()
                    request.sortDescriptors = [NSSortDescriptor(keyPath: \ReportEntity.generatedAt, ascending: false)]
                    request.fetchLimit = limit
                    
                    let reportEntities = try context.fetch(request)
                    let reports = reportEntities.map { self.convertToReport() }
                    
                    continuation.resume(returning: reports)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    func fetchReportsForDateRange(from startDate: Date, to endDate: Date) async throws -> [Report] {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<ReportEntity> = ReportEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "night.date >= %@ AND night.date <= %@", startDate as NSDate, endDate as NSDate)
                    request.sortDescriptors = [NSSortDescriptor(keyPath: \ReportEntity.generatedAt, ascending: false)]
                    
                    let reportEntities = try context.fetch(request)
                    let reports = reportEntities.map { self.convertToReport() }
                    
                    continuation.resume(returning: reports)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Update Report
    func updateReport(_ report: Report) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<ReportEntity> = ReportEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "id == %@", report.id)
                    request.fetchLimit = 1
                    
                    let reportEntities = try context.fetch(request)
                    if let reportEntity = reportEntities.first {
                        reportEntity.content = report.content
                        reportEntity.categories = try? JSONEncoder().encode(report.categories)
                        reportEntity.suggestions = try? JSONEncoder().encode(report.suggestions)
                        reportEntity.generatedAt = report.generatedAt
                        
                        self.persistenceController.saveContext(context)
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: ReportStoreError.reportNotFound)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Delete Report
    func deleteReport(_ report: Report) async throws {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<ReportEntity> = ReportEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "id == %@", report.id)
                    request.fetchLimit = 1
                    
                    let reportEntities = try context.fetch(request)
                    if let reportEntity = reportEntities.first {
                        context.delete(reportEntity)
                        self.persistenceController.saveContext(context)
                        continuation.resume()
                    } else {
                        continuation.resume(throwing: ReportStoreError.reportNotFound)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Export Reports
    func exportReports() async throws -> Data {
        let context = persistenceController.backgroundContext
        
        return try await withCheckedThrowingContinuation { continuation in
            context.perform {
                do {
                    let request: NSFetchRequest<ReportEntity> = ReportEntity.fetchRequest()
                    request.sortDescriptors = [NSSortDescriptor(keyPath: \ReportEntity.generatedAt, ascending: false)]
                    
                    let reportEntities = try context.fetch(request)
                    let reports = reportEntities.map { self.convertToReport() }
                    
                    let exportData = try JSONEncoder().encode(reports)
                    continuation.resume(returning: exportData)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    private func convertToReport(_ entity: ReportEntity) -> Report {
        let categories: [SleepCategory] = {
            guard let data = entity.categories,
                  let decoded = try? JSONDecoder().decode([SleepCategory].self, from: data) else {
                return []
            }
            return decoded
        }()
        
        let suggestions: [Suggestion] = {
            guard let data = entity.suggestions,
                  let decoded = try? JSONDecoder().decode([Suggestion].self, from: data) else {
                return []
            }
            return decoded
        }()
        
        return Report(
            id: entity.id ?? UUID().uuidString,
            content: entity.content ?? "",
            categories: categories,
            suggestions: suggestions,
            generatedAt: entity.generatedAt ?? Date(),
            createdAt: entity.createdAt ?? Date()
        )
    }
}

// MARK: - Report Store Errors
enum ReportStoreError: Error, LocalizedError {
    case reportNotFound
    case nightNotFound
    case invalidData
    case saveFailed
    
    var errorDescription: String? {
        switch self {
        case .reportNotFound:
            return "Report not found"
        case .nightNotFound:
            return "Night not found"
        case .invalidData:
            return "Invalid report data"
        case .saveFailed:
            return "Failed to save report data"
        }
    }
}
