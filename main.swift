import UIKit

enum Variant: Int, CaseIterable {
    case tableView, viewInteraction, viewInteractionNoDelay, buttonMenu, libraryReplica, noMenu
    var title: String {
        switch self {
        case .tableView: return "Table"
        case .viewInteraction: return "View"
        case .viewInteractionNoDelay: return "View0"
        case .buttonMenu: return "Btn"
        case .libraryReplica: return "Lib"
        case .noMenu: return "None"
        }
    }
}

final class Log {
    static let shared = Log()
    weak var label: UILabel?
    var menus = 0, taps = 0
    var offset: CGFloat = 0
    func refresh() { label?.text = "offset \(Int(offset)) menus \(menus) taps \(taps)" }
}

func makeMenu() -> UIMenu {
    UIMenu(title: "", children: [UIAction(title: "Rename") { _ in }, UIAction(title: "Delete") { _ in }])
}

// Plain view row with an explicit UIContextMenuInteraction.
final class InteractionRow: UIView, UIContextMenuInteractionDelegate {
    init(text: String) {
        super.init(frame: .zero)
        let l = UILabel(); l.text = text; l.frame = CGRect(x: 16, y: 0, width: 300, height: 64)
        addSubview(l); backgroundColor = .secondarySystemBackground
        addInteraction(UIContextMenuInteraction(delegate: self))
    }
    required init?(coder: NSCoder) { fatalError() }
    func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation p: CGPoint) -> UIContextMenuConfiguration? {
        Log.shared.menus += 1; Log.shared.refresh()
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in makeMenu() }
    }
}

// UIButton with its built-in menu, opened on long press.
final class ButtonMenuRow: UIButton {
    init(text: String) {
        super.init(frame: .zero)
        setTitle(text, for: .normal); setTitleColor(.label, for: .normal)
        contentHorizontalAlignment = .leading; backgroundColor = .secondarySystemBackground
        menu = makeMenu(); showsMenuAsPrimaryAction = false
        addAction(UIAction { _ in Log.shared.taps += 1; Log.shared.refresh() }, for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }
}

// Same structure as @react-native-menu/menu 2.x MenuViewImplementation:
// UIButton with `menu`, showsMenuAsPrimaryAction = false, plus an extra UIContextMenuInteraction.
final class LibraryReplicaRow: UIButton {
    init(text: String) {
        super.init(frame: .zero)
        setTitle(text, for: .normal); setTitleColor(.label, for: .normal)
        contentHorizontalAlignment = .leading; backgroundColor = .secondarySystemBackground
        addInteraction(UIContextMenuInteraction(delegate: self))
        menu = makeMenu(); showsMenuAsPrimaryAction = false
        addAction(UIAction { _ in Log.shared.taps += 1; Log.shared.refresh() }, for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func contextMenuInteraction(_ i: UIContextMenuInteraction, configurationForMenuAtLocation p: CGPoint) -> UIContextMenuConfiguration? {
        Log.shared.menus += 1; Log.shared.refresh()
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { [weak self] _ in self?.menu }
    }
}

final class TableVC: UITableViewController {
    override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 40 }
    override func tableView(_ t: UITableView, cellForRowAt ip: IndexPath) -> UITableViewCell {
        let c = UITableViewCell(style: .default, reuseIdentifier: nil)
        c.textLabel?.text = "Row \(ip.row)"; return c
    }
    override func tableView(_ t: UITableView, heightForRowAt ip: IndexPath) -> CGFloat { 72 }
    override func tableView(_ t: UITableView, didSelectRowAt ip: IndexPath) { Log.shared.taps += 1; Log.shared.refresh(); t.deselectRow(at: ip, animated: false) }
    override func tableView(_ t: UITableView, contextMenuConfigurationForRowAt ip: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
        Log.shared.menus += 1; Log.shared.refresh()
        return UIContextMenuConfiguration(identifier: nil, previewProvider: nil) { _ in makeMenu() }
    }
    override func scrollViewDidScroll(_ s: UIScrollView) { Log.shared.offset = s.contentOffset.y + s.adjustedContentInset.top; Log.shared.refresh() }
}

final class ScrollHost: UIView, UIScrollViewDelegate {
    let scroll = RNLikeScrollView()
    init(variant: Variant) {
        super.init(frame: .zero)
        scroll.delegate = self
        if variant != .viewInteraction {
            // React Native's iOS ScrollView configuration.
            scroll.delaysContentTouches = false
        }
        addSubview(scroll)
        var y: CGFloat = 0
        for i in 0..<40 {
            let text = "Row \(i)"
            let row: UIView
            switch variant {
            case .viewInteraction, .viewInteractionNoDelay: row = InteractionRow(text: text)
            case .buttonMenu: row = ButtonMenuRow(text: text)
            case .noMenu: let v = UIView(); v.backgroundColor = .secondarySystemBackground; v.isAccessibilityElement = true; row = v
            default: row = LibraryReplicaRow(text: text)
            }
            row.frame = CGRect(x: 0, y: y, width: 1000, height: 64)
            row.accessibilityLabel = text
            scroll.addSubview(row); y += 72
        }
        scroll.contentSize = CGSize(width: 0, height: y)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); scroll.frame = bounds }
    func scrollViewDidScroll(_ s: UIScrollView) { Log.shared.offset = s.contentOffset.y; Log.shared.refresh() }
}

// RN's RCTScrollViewComponentView returns YES for UIControl content (no ancestor JS responder).
final class RNLikeScrollView: UIScrollView {
    override func touchesShouldCancel(in view: UIView) -> Bool { delaysContentTouches ? super.touchesShouldCancel(in: view) : true }
}

final class RootVC: UIViewController {
    let seg = UISegmentedControl(items: Variant.allCases.map { $0.title })
    let status = UILabel()
    var content: UIView?
    var table: TableVC?
    override func viewDidLoad() {
        super.viewDidLoad(); view.backgroundColor = .systemBackground
        status.font = .monospacedSystemFont(ofSize: 15, weight: .regular)
        status.accessibilityIdentifier = "status"
        Log.shared.label = status
        seg.addTarget(self, action: #selector(changed), for: .valueChanged)
        view.addSubview(seg); view.addSubview(status)
        seg.selectedSegmentIndex = 0; changed()
    }
    override func viewDidLayoutSubviews() {
        let top = view.safeAreaInsets.top
        seg.frame = CGRect(x: 8, y: top + 4, width: view.bounds.width - 16, height: 32)
        status.frame = CGRect(x: 8, y: top + 40, width: view.bounds.width - 16, height: 24)
        content?.frame = CGRect(x: 0, y: top + 70, width: view.bounds.width, height: view.bounds.height - top - 70)
    }
    @objc func changed() {
        content?.removeFromSuperview(); table?.removeFromParent(); table = nil
        Log.shared.offset = 0; Log.shared.menus = 0; Log.shared.taps = 0
        let v = Variant(rawValue: seg.selectedSegmentIndex)!
        if v == .tableView {
            let t = TableVC(style: .plain); addChild(t); table = t; content = t.view
        } else { content = ScrollHost(variant: v) }
        view.addSubview(content!); view.setNeedsLayout(); Log.shared.refresh()
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let ws = scene as? UIWindowScene else { return }
        window = UIWindow(windowScene: ws); window?.rootViewController = RootVC(); window?.makeKeyAndVisible()
    }
}

final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ a: UIApplication, configurationForConnecting s: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: nil, sessionRole: s.role); c.delegateClass = SceneDelegate.self; return c
    }
}

UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(AppDelegate.self))
