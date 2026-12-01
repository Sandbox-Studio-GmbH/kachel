import Foundation
import ObjectiveC
import os

/// Setzt für ausgewählte Widget-Arten den (nicht öffentlichen) Hintergrundstil, den iOS für
/// transparente bzw. weichgezeichnete Systemwidgets nutzt.
///
/// Ablauf: Die Methode, über die iOS die Widget-Beschreibungen abholt, wird umgeleitet.
/// Das Ergebnis wird archiviert, mit `KachelFetchResult` entpackt, in den Beschreibungen wird
/// `preferredBackgroundStyle` gesetzt, dann wird alles unter dem Originalklassennamen zurückverpackt.
/// Schlägt irgendein Schritt fehl, geht das unveränderte Original an iOS – Widgets funktionieren dann normal.
enum DescriptorHook {
    static let log = Logger(subsystem: "dev.sandbox-studios.kachel", category: "hook")
    private static let selector = NSSelectorFromString("getAllCurrentDescriptorsWithCompletion:")
    private static let exportedObject = "_TtCC9WidgetKit24WidgetExtensionXPCServer14ExportedObject"

    /// Widget-Art → Hintergrundstil.
    static var styles: [String: Int] = [:]

    private typealias Original = @convention(c) (AnyObject, Selector, Completion) -> Void
    private typealias Completion = @convention(block) (AnyObject?) -> Void

    static func install(styles: [String: Int]) {
        self.styles = styles
        guard !styles.isEmpty,
              let cls = NSClassFromString(exportedObject),
              let method = class_getInstanceMethod(cls, selector) else {
            log.notice("HOOK not available")
            return
        }
        let original = unsafeBitCast(method_getImplementation(method), to: Original.self)
        let replacement: @convention(block) (AnyObject, @escaping Completion) -> Void = { obj, completion in
            // Nur Blöcke mit genau einem Objekt-Argument anfassen, sonst Original weiterreichen.
            let sig = blockSignature(unsafeBitCast(completion, to: AnyObject.self)) ?? "nil"
            guard sig.hasPrefix("v16@?0@8") else {
                original(obj, selector, completion)
                return
            }
            let done = completion
            let wrapped: Completion = { result in
                done(result.flatMap(patched) ?? result)
            }
            original(obj, selector, wrapped)
        }
        method_setImplementation(method, imp_implementationWithBlock(replacement))
        log.notice("HOOK installed for \(styles.count) kinds")
    }

    /// Ergebnis mit geänderten Hintergrundstilen – oder nil bei jedem Problem.
    private static func patched(_ result: AnyObject) -> AnyObject? {
        let resultClassName = NSStringFromClass(type(of: result))
        do {
            let data = try NSKeyedArchiver.archivedData(withRootObject: result, requiringSecureCoding: false)
            let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
            unarchiver.requiresSecureCoding = false
            unarchiver.setClass(KachelFetchResult.self, forClassName: resultClassName)
            let decoded = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey)
            guard let mine = decoded as? KachelFetchResult else {
                log.error("HOOK decode gave \(decoded.map { String(describing: type(of: $0)) } ?? "nil", privacy: .public) for \(resultClassName, privacy: .public)")
                return nil
            }
            unarchiver.finishDecoding()

            var changed = 0
            mine.widgets = mine.widgets.map { d in
                guard let kind = d.value(forKey: "kind") as? String, let style = styles[kind],
                      let mutable = d.mutableCopy() as? NSObject else { return d }
                mutable.setValue(style, forKey: "preferredBackgroundStyle")
                changed += 1
                return (mutable.copy() as AnyObject)
            }

            let archiver = NSKeyedArchiver(requiringSecureCoding: false)
            archiver.setClassName(resultClassName, for: KachelFetchResult.self)
            archiver.encode(mine, forKey: NSKeyedArchiveRootObjectKey)
            archiver.finishEncoding()
            let back = try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
            back.requiresSecureCoding = false
            guard let rebuilt = back.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as AnyObject?,
                  NSStringFromClass(type(of: rebuilt)) == resultClassName else {
                log.error("HOOK rebuild failed")
                return nil
            }
            log.notice("HOOK patched \(changed) descriptors")
            return rebuilt
        } catch {
            log.error("HOOK failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    /// Signatur eines Objective-C-Blocks (Block-ABI).
    private static func blockSignature(_ block: AnyObject) -> String? {
        let p = UnsafeRawPointer(Unmanaged.passUnretained(block).toOpaque())
        let flags = p.load(fromByteOffset: 8, as: Int32.self)
        guard flags & (1 << 30) != 0 else { return nil }
        let desc = p.load(fromByteOffset: 24, as: UnsafeRawPointer.self)
        let offset = flags & (1 << 25) != 0 ? 32 : 16
        return String(cString: desc.load(fromByteOffset: offset, as: UnsafePointer<CChar>.self))
    }
}

/// Spiegel des internen Ergebnisobjekts (gleiche Archiv-Schlüssel).
final class KachelFetchResult: NSObject, NSSecureCoding {
    static var supportsSecureCoding: Bool { true }

    var widgets: [AnyObject] = []
    var controls: AnyObject?
    var activities: AnyObject?

    required init?(coder: NSCoder) {
        widgets = (coder.decodeObject(forKey: "widgetDescriptors") as? [AnyObject]) ?? []
        controls = coder.decodeObject(forKey: "controlDescriptors") as AnyObject?
        activities = coder.decodeObject(forKey: "activityDescriptors") as AnyObject?
    }

    func encode(with coder: NSCoder) {
        coder.encode(widgets as NSArray, forKey: "widgetDescriptors")
        coder.encode(controls, forKey: "controlDescriptors")
        coder.encode(activities, forKey: "activityDescriptors")
    }
}
