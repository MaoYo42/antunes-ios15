import AVFoundation
import SwiftUI
#if os(iOS)
import PhotosUI
import UIKit
#endif

// MARK: - AVAssetImageGenerator iOS 15 Compat

extension AVAssetImageGenerator {
    func compatCGImage(at time: CMTime) async throws -> CGImage {
        if #available(iOS 16.0, macOS 13.0, *) {
            return try await self.image(at: time).image
        } else {
            return try copyCGImage(at: time, actualTime: nil)
        }
    }
}

// MARK: - Navigation Compat

struct CompatNavigationStack<Content: View>: View {
    private let path: Binding<[Destination]>?
    private let content: Content

    init(path: Binding<[Destination]>, @ViewBuilder content: () -> Content) {
        self.path = path
        self.content = content()
    }

    init(@ViewBuilder content: () -> Content) {
        self.path = nil
        self.content = content()
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            if let path {
                NavigationStack(path: path) { content }
            } else {
                NavigationStack { content }
            }
        } else {
            #if os(iOS)
            if let path {
                NavigationView {
                    CompatPathNode(path: path, index: 0) {
                        content
                    }
                }
                .navigationViewStyle(.stack)
            } else {
                NavigationView {
                    content
                }
                .navigationViewStyle(.stack)
            }
            #else
            NavigationView {
                content
            }
            #endif
        }
    }
}

private struct CompatPathNode<Content: View>: View {
    @Binding var path: [Destination]
    let index: Int
    let content: Content

    init(path: Binding<[Destination]>, index: Int, @ViewBuilder content: () -> Content) {
        self._path = path
        self.index = index
        self.content = content()
    }

    private var isActive: Binding<Bool> {
        Binding(
            get: { path.count > index },
            set: { active in
                if !active && path.count > index {
                    path.removeSubrange(index...)
                }
            }
        )
    }

    var body: some View {
        content
            .background(
                NavigationLink(isActive: isActive) {
                    CompatLazyPathPush(path: $path, index: index)
                } label: {
                    EmptyView()
                }
                .hidden()
            )
    }
}

/// Breaks static type recursion on iOS 15 SwiftUI AttributeGraph by erasing
/// the next navigation level to `AnyView` and constructing it lazily only when pushed.
private struct CompatLazyPathPush: View {
    @Binding var path: [Destination]
    let index: Int

    var body: some View {
        if path.count > index {
            AnyView(
                CompatPathNode(path: $path, index: index + 1) {
                    KumoneDestinationView(destination: path[index])
                }
            )
        } else {
            EmptyView()
        }
    }
}

/// Breaks mutual static type recursion (`CompatNavigationLink` -> `KumoneDestinationView` -> `CompatNavigationLink`)
/// and defers destination construction until the user actually taps the link on iOS 15.
private struct CompatLazyDestination: View {
    let destination: Destination

    var body: some View {
        AnyView(KumoneDestinationView(destination: destination))
    }
}

struct CompatNavigationLink<Label: View>: View {
    let value: Destination
    let label: () -> Label

    init(value: Destination, @ViewBuilder label: @escaping () -> Label) {
        self.value = value
        self.label = label
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            NavigationLink(value: value, label: label)
        } else {
            NavigationLink {
                CompatLazyDestination(destination: value)
            } label: {
                label()
            }
        }
    }
}

// MARK: - LabeledContent & ViewThatFits Compat

struct CompatLabeledContent<Label: View, Content: View>: View {
    let label: () -> Label
    let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content, @ViewBuilder label: @escaping () -> Label) {
        self.content = content
        self.label = label
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            LabeledContent(content: content, label: label)
        } else {
            HStack {
                label()
                Spacer()
                content()
                    .foregroundColor(.secondary)
            }
        }
    }
}

extension CompatLabeledContent where Label == Text {
    init(_ title: String, @ViewBuilder content: @escaping () -> Content) {
        self.init(content: content, label: { Text(title) })
    }

    init(_ titleKey: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) {
        self.init(content: content, label: { Text(titleKey) })
    }
}

extension CompatLabeledContent where Label == Text, Content == Text {
    init(_ title: String, value: String) {
        self.init(content: { Text(value) }, label: { Text(title) })
    }

    init(_ titleKey: LocalizedStringKey, value: String) {
        self.init(content: { Text(value) }, label: { Text(titleKey) })
    }
}

struct CompatViewThatFits<Content: View>: View {
    let axes: Axis.Set
    let content: () -> Content

    init(in axes: Axis.Set = [.horizontal, .vertical], @ViewBuilder content: @escaping () -> Content) {
        self.axes = axes
        self.content = content
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            ViewThatFits(in: axes, content: content)
        } else {
            content()
        }
    }
}

// MARK: - PresentationDetent Compat

enum CompatPresentationDetent: Hashable {
    case medium
    case large
    case fraction(CGFloat)
    case height(CGFloat)

    @available(iOS 16.0, macOS 13.0, *)
    var native: PresentationDetent {
        switch self {
        case .medium: return .medium
        case .large: return .large
        case .fraction(let f): return .fraction(f)
        case .height(let h): return .height(h)
        }
    }
}

// MARK: - GeometryChange Compat

private struct CompatGeometryPreferenceKey<T: Equatable>: PreferenceKey {
    static var defaultValue: T? { nil }
    static func reduce(value: inout T?, nextValue: () -> T?) {
        value = nextValue() ?? value
    }
}

// MARK: - View Modifier Shims

extension View {
    @ViewBuilder
    func compatScrollIndicatorsHidden(_ axes: Axis.Set = [.vertical, .horizontal]) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.scrollIndicators(.hidden, axes: axes)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatScrollIndicatorsAutomatic(_ axes: Axis.Set = [.vertical, .horizontal]) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.scrollIndicators(.automatic, axes: axes)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarBackgroundHiddenForNavBar() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.toolbarBackground(.hidden, for: .navigationBar)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarBackgroundVisibleForNavBar() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.toolbarBackground(.visible, for: .navigationBar)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarBackgroundAutomaticForNavBar() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.toolbarBackground(.automatic, for: .navigationBar)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarHiddenForTabBar() -> some View {
        #if os(iOS)
        if #available(iOS 16.0, *) {
            self.toolbar(.hidden, for: .tabBar)
        } else {
            self
        }
        #else
        self
        #endif
    }

    @ViewBuilder
    func compatToolbarColorScheme(_ scheme: ColorScheme?) -> some View {
        #if os(iOS)
        if #available(iOS 16.0, *) {
            self.toolbarColorScheme(scheme, for: .navigationBar)
        } else {
            self
        }
        #else
        self
        #endif
    }

    @ViewBuilder
    func compatPresentationDetents(_ detents: Set<CompatPresentationDetent>) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.presentationDetents(Set(detents.map(\.native)))
        } else {
            self
        }
    }

    @ViewBuilder
    func compatPresentationDetents(_ detents: Set<CompatPresentationDetent>, selection: Binding<CompatPresentationDetent>) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            let nativeBinding = Binding<PresentationDetent>(
                get: { selection.wrappedValue.native },
                set: { newVal in
                    if newVal == .medium { selection.wrappedValue = .medium }
                    else if newVal == .large { selection.wrappedValue = .large }
                }
            )
            self.presentationDetents(Set(detents.map(\.native)), selection: nativeBinding)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatPresentationDragIndicator(_ visibility: Visibility) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.presentationDragIndicator(visibility)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatScrollDismissesKeyboardInteractively() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.scrollDismissesKeyboard(.interactively)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatScrollDismissesKeyboardImmediately() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.scrollDismissesKeyboard(.immediately)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatContentTransitionNumeric(countsDown: Bool = false) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.contentTransition(.numericText(countsDown: countsDown))
        } else {
            self
        }
    }

    @ViewBuilder
    func compatContentTransitionInterpolate() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.contentTransition(.interpolate)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatGroupedFormStyle() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.formStyle(.grouped)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatScrollContentBackgroundHidden() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.scrollContentBackground(.hidden)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatScrollDisabled(_ disabled: Bool) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.scrollDisabled(disabled)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatMenuOrderFixed() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.menuOrder(.fixed)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatNavigationDestination<V: View>(isPresented: Binding<Bool>, @ViewBuilder destination: @escaping () -> V) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.navigationDestination(isPresented: isPresented, destination: destination)
        } else {
            self.background(
                NavigationLink(isActive: isPresented, destination: destination) {
                    EmptyView()
                }
                .hidden()
            )
        }
    }

    @ViewBuilder
    func compatOnGeometryChange<T: Equatable>(
        for type: T.Type,
        of transform: @escaping (GeometryProxy) -> T,
        action: @escaping (T) -> Void
    ) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.onGeometryChange(for: type, of: transform, action: action)
        } else {
            self.background(
                GeometryReader { proxy in
                    Color.clear.preference(key: CompatGeometryPreferenceKey<T>.self, value: transform(proxy))
                }
            )
            .onPreferenceChange(CompatGeometryPreferenceKey<T>.self) { value in
                if let value { action(value) }
            }
        }
    }

    @ViewBuilder
    func compatOnGeometryChange<T: Equatable>(
        for type: T.Type,
        of transform: @escaping (GeometryProxy) -> T,
        action: @escaping (_ oldValue: T, _ newValue: T) -> Void
    ) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            self.onGeometryChange(for: type, of: transform, action: action)
        } else {
            self.modifier(CompatGeometryChangeTwoArgModifier(transform: transform, action: action))
        }
    }
}

private struct CompatGeometryChangeTwoArgModifier<T: Equatable>: ViewModifier {
    let transform: (GeometryProxy) -> T
    let action: (T, T) -> Void
    @State private var lastValue: T?

    func body(content: Content) -> some View {
        content
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(key: CompatGeometryPreferenceKey<T>.self, value: transform(proxy))
                }
            )
            .onPreferenceChange(CompatGeometryPreferenceKey<T>.self) { value in
                guard let value else { return }
                let old = lastValue ?? value
                if lastValue == nil || old != value {
                    lastValue = value
                    action(old, value)
                }
            }
    }
}

// MARK: - iOS 15 PHPicker Sheet Helper

#if os(iOS)
struct CompatPHPickerSheet: UIViewControllerRepresentable {
    let filter: PHPickerFilter
    let selectionLimit: Int
    let onPickData: ([Data]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPickData: onPickData)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = filter
        config.selectionLimit = selectionLimit
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPickData: ([Data]) -> Void
        init(onPickData: @escaping ([Data]) -> Void) { self.onPickData = onPickData }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard !results.isEmpty else {
                onPickData([])
                return
            }
            let group = DispatchGroup()
            var datas = Array<Data?>(repeating: nil, count: results.count)
            for (idx, result) in results.enumerated() {
                let provider = result.itemProvider
                if provider.hasItemConformingToTypeIdentifier("public.image") {
                    group.enter()
                    provider.loadDataRepresentation(forTypeIdentifier: "public.image") { data, _ in
                        datas[idx] = data
                        group.leave()
                    }
                } else if provider.hasItemConformingToTypeIdentifier("public.movie") {
                    group.enter()
                    provider.loadFileRepresentation(forTypeIdentifier: "public.movie") { url, _ in
                        if let url { datas[idx] = try? Data(contentsOf: url) }
                        group.leave()
                    }
                }
            }
            group.notify(queue: .main) {
                self.onPickData(datas.compactMap { $0 })
            }
        }
    }
}

enum CompatSharePresenter {
    @MainActor
    static func present(items: [Any]) {
        guard let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = top.view
        top.present(activity, animated: true)
    }
}
#endif

// MARK: - Additional Shims (ContentTransition, Toolbar, ImageRenderer, Drag/Drop, Generic Nav)

extension View {
    @ViewBuilder
    func compatContentTransitionOpacity(enabled: Bool = true) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.contentTransition(enabled ? .opacity : .identity)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarBackground(_ visibility: Visibility) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.toolbarBackground(visibility, for: .navigationBar)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarBackgroundUltraThinMaterial() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarVisibility(_ visibility: Visibility) -> some View {
        #if os(iOS)
        if #available(iOS 16.0, *) {
            self.toolbar(visibility, for: .navigationBar)
        } else {
            self.navigationBarHidden(visibility == .hidden)
        }
        #else
        self
        #endif
    }

    @ViewBuilder
    func compatScrollContentBackgroundAutomatic() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.scrollContentBackground(.automatic)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatDraggable(_ payload: @autoclosure @escaping () -> String) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.draggable(payload())
        } else {
            self
        }
    }

    @ViewBuilder
    func compatDropDestinationString(
        action: @escaping ([String], CGPoint) -> Bool,
        isTargeted: @escaping (Bool) -> Void = { _ in }
    ) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.dropDestination(for: String.self, action: action, isTargeted: isTargeted)
        } else {
            self
        }
    }
}

#if os(iOS)
@MainActor
func compatRenderUIImage<V: View>(view: V, width: CGFloat? = nil, height: CGFloat? = nil, scale: CGFloat = 3) -> UIImage? {
    if #available(iOS 16.0, *) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        if width != nil || height != nil {
            renderer.proposedSize = ProposedViewSize(width: width, height: height)
        }
        return renderer.uiImage
    } else {
        let controller = UIHostingController(rootView: view)
        controller.view.backgroundColor = .clear
        let targetWidth = width ?? 360
        let fitting = controller.sizeThatFits(in: CGSize(width: targetWidth, height: height ?? UIView.layoutFittingCompressedSize.height))
        let size = CGSize(width: width ?? max(1, fitting.width), height: height ?? max(1, fitting.height))
        controller.view.bounds = CGRect(origin: .zero, size: size)
        controller.view.layoutIfNeeded()
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            controller.view.drawHierarchy(in: controller.view.bounds, afterScreenUpdates: true)
        }
    }
}
#endif

struct CompatGenericNavigationStack<Element: Hashable, DestinationView: View, Content: View>: View {
    @Binding var path: [Element]
    let destinationBuilder: (Element) -> DestinationView
    let content: () -> Content

    init(
        path: Binding<[Element]>,
        @ViewBuilder destination: @escaping (Element) -> DestinationView,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self._path = path
        self.destinationBuilder = destination
        self.content = content
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            NavigationStack(path: $path) {
                content()
                    .navigationDestination(for: Element.self, destination: destinationBuilder)
            }
        } else {
            #if os(iOS)
            NavigationView {
                CompatGenericPathNode(path: $path, index: 0, destinationBuilder: destinationBuilder) {
                    content()
                }
            }
            .navigationViewStyle(.stack)
            #else
            NavigationView {
                content()
            }
            #endif
        }
    }
}

private struct CompatGenericPathNode<Element: Hashable, DestinationView: View, Content: View>: View {
    @Binding var path: [Element]
    let index: Int
    let destinationBuilder: (Element) -> DestinationView
    let content: Content

    init(
        path: Binding<[Element]>,
        index: Int,
        destinationBuilder: @escaping (Element) -> DestinationView,
        @ViewBuilder content: () -> Content
    ) {
        self._path = path
        self.index = index
        self.destinationBuilder = destinationBuilder
        self.content = content()
    }

    private var isActive: Binding<Bool> {
        Binding(
            get: { path.count > index },
            set: { active in
                if !active && path.count > index {
                    path.removeSubrange(index...)
                }
            }
        )
    }

    var body: some View {
        content
            .background(
                NavigationLink(isActive: isActive) {
                    CompatLazyGenericPush(path: $path, index: index, destinationBuilder: destinationBuilder)
                } label: {
                    EmptyView()
                }
                .hidden()
            )
    }
}

private struct CompatLazyGenericPush<Element: Hashable, DestinationView: View>: View {
    @Binding var path: [Element]
    let index: Int
    let destinationBuilder: (Element) -> DestinationView

    var body: some View {
        if path.count > index {
            AnyView(
                CompatGenericPathNode(path: $path, index: index + 1, destinationBuilder: destinationBuilder) {
                    destinationBuilder(path[index])
                }
            )
        } else {
            EmptyView()
        }
    }
}

struct CompatAxisStack<Content: View>: View {
    let horizontal: Bool
    let hSpacing: CGFloat
    let vSpacing: CGFloat
    let content: () -> Content

    init(horizontal: Bool, hSpacing: CGFloat, vSpacing: CGFloat, @ViewBuilder content: @escaping () -> Content) {
        self.horizontal = horizontal
        self.hSpacing = hSpacing
        self.vSpacing = vSpacing
        self.content = content
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            let layout = horizontal
                ? AnyLayout(HStackLayout(spacing: hSpacing))
                : AnyLayout(VStackLayout(spacing: vSpacing))
            layout { content() }
        } else if horizontal {
            HStack(spacing: hSpacing) { content() }
        } else {
            VStack(spacing: vSpacing) { content() }
        }
    }
}
