import AppKit
import ObjectiveC
import SwiftUI

/// SwiftUI's Table header is drawn as AppKit's grey bar with a divider between every column,
/// which looks out of place over the main window's wash. Put this behind a Table and its header
/// keeps only the column titles and the sort arrow, over a single hairline.
struct QuietTableHeader: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { Finder() }
    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { (nsView as? Finder)?.restyle() }   // after SwiftUI has built the columns
    }

    final class Finder: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            DispatchQueue.main.async { self.restyle() }
        }

        func restyle() {
            guard let root = window?.contentView else { return }
            for table in Self.tables(in: root) {
                guard let header = table.headerView else { continue }
                var changed = false
                for column in table.tableColumns where Self.hideBezel(of: column.headerCell) { changed = true }
                if changed { header.needsDisplay = true }
                Self.addHairline(to: header)
            }
        }

        private static func tables(in view: NSView) -> [NSTableView] {
            if let table = view as? NSTableView { return [table] }
            return view.subviews.flatMap(tables)
        }

        /// SwiftUI's header cell draws the grey fill and the dividers in a private
        /// `_drawBezelWithFrame:highlighted:inView:`. Each cell is moved to a subclass made here
        /// that draws no bezel and is otherwise the same, so titles, the bold sorted column and
        /// its arrow stay as SwiftUI draws them. If that method isn't there (another macOS),
        /// nothing changes and the header looks as before.
        private static let bezel = NSSelectorFromString("_drawBezelWithFrame:highlighted:inView:")
        private static var quietClasses: [ObjectIdentifier: AnyClass] = [:]

        private static func hideBezel(of cell: NSTableHeaderCell) -> Bool {
            let original: AnyClass = type(of: cell)
            if NSStringFromClass(original).hasPrefix("Quiet_") { return false }
            guard let method = class_getInstanceMethod(original, bezel) else { return false }
            let quiet: AnyClass
            if let made = quietClasses[ObjectIdentifier(original)] {
                quiet = made
            } else {
                let name = "Quiet_" + NSStringFromClass(original)
                guard let made = objc_getClass(name) as? AnyClass ?? objc_allocateClassPair(original, name, 0) else { return false }
                if objc_getClass(name) == nil || class_getInstanceMethod(made, bezel) == method {
                    let skip: @convention(block) (AnyObject, NSRect, Bool, NSView) -> Void = { _, _, _, _ in }
                    class_addMethod(made, bezel, imp_implementationWithBlock(skip), method_getTypeEncoding(method))
                    // Titles in small, spaced capitals; SwiftUI's own code still draws them and the sort arrow.
                    let titleSel = #selector(getter: NSCell.attributedStringValue)
                    if let titleMethod = class_getInstanceMethod(original, titleSel) {
                        typealias Title = @convention(c) (AnyObject, Selector) -> NSAttributedString
                        let superTitle = unsafeBitCast(method_getImplementation(titleMethod), to: Title.self)
                        let title: @convention(block) (AnyObject) -> NSAttributedString = { cell in
                            quietTitle(superTitle(cell, titleSel))
                        }
                        class_addMethod(made, titleSel, imp_implementationWithBlock(title), method_getTypeEncoding(titleMethod))
                    }
                    objc_registerClassPair(made)
                }
                quietClasses[ObjectIdentifier(original)] = made
                quiet = made
            }
            object_setClass(cell, quiet)
            return true
        }

        /// "Session" → "SESSION" in a smaller font with wider spacing; the sorted column (which
        /// SwiftUI sets in a heavier font) stays in the primary colour, the rest go secondary.
        private static func quietTitle(_ title: NSAttributedString) -> NSAttributedString {
            guard title.length > 0 else { return title }
            var attributes = title.attributes(at: 0, effectiveRange: nil)
            let font = attributes[.font] as? NSFont ?? .systemFont(ofSize: 11)
            let traits = font.fontDescriptor.object(forKey: .traits) as? [NSFontDescriptor.TraitKey: Any]
            let sorted = (traits?[.weight] as? CGFloat ?? 0) > 0.1
            attributes[.font] = NSFont.systemFont(ofSize: 10, weight: sorted ? .bold : .semibold)
            attributes[.kern] = 0.8
            attributes[.foregroundColor] = sorted ? NSColor.labelColor : NSColor.secondaryLabelColor
            return NSAttributedString(string: title.string.uppercased(), attributes: attributes)
        }

        /// One thin line under the whole header, where the grey bar used to end.
        private static func addHairline(to header: NSTableHeaderView) {
            let id = NSUserInterfaceItemIdentifier("quietHeaderLine")
            guard !header.subviews.contains(where: { $0.identifier == id }) else { return }
            let line = NSBox()
            line.identifier = id
            line.boxType = .custom
            line.borderWidth = 0
            line.fillColor = NSColor.separatorColor.withAlphaComponent(0.5)
            line.frame = NSRect(x: 0, y: header.bounds.maxY - 1, width: header.bounds.width, height: 1)
            line.autoresizingMask = [.width, .minYMargin]
            header.addSubview(line)
        }
    }
}
