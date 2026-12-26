//
//  FetchedResultsChangeReceiver.swift
//  mennikki
//

import CoreData

/// NSFetchedResultsController の「中身が変わった」という知らせを、クロージャに渡す。
/// 知らせを受け取る側は NSObject である必要があるので、ViewModel とは別に持つ
final class FetchedResultsChangeReceiver: NSObject, NSFetchedResultsControllerDelegate {
    var onChange: (() -> Void)?

    func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) {
        onChange?()
    }
}
