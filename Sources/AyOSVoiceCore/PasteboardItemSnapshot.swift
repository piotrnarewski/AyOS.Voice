import AppKit
import Foundation

public enum PasteboardItemSnapshot {
    public static func snapshot(items: [NSPasteboardItem]) -> [NSPasteboardItem] {
        items.map { item in
            let snapshot = NSPasteboardItem()

            for type in item.types {
                if let data = item.data(forType: type) {
                    snapshot.setData(data, forType: type)
                }
            }

            return snapshot
        }
    }
}
