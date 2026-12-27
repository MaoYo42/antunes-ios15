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
    private let content: () -> Content

    init(path: Binding<[Destination]>, @ViewBuilder content: @escaping () -> Content) {
        self.path = path
        self.content = content
    }

    init(@ViewBuilder content: @escaping () -> Content) {
        self.path = nil
        self.content = content
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            if let path {
                NavigationStack(path: path, root: content)
            } else {
                NavigationStack(root: content)
            }
        } else {
            #if os(iOS)
            if let path {
                NavigationView {
                    CompatPathNode(path: path, index: 0) {
                        AnyView(content())
                    }
                }
                .navigationViewStyle(.stack)
            } else {
                NavigationView {
                    content()
                }
                .navigationViewStyle(.stack)
            }
            #else
            NavigationView {
                content()
            }
            #endif
        }
    }
}

private struct CompatPathNode: View {
    @Binding var path: [Destination]
    let index: Int
    let content: () -> AnyView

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
        content()
            .background(
                NavigationLink(isActive: isActive) {
                    if path.count > index {
                        CompatPathNode(path: $path, index: index + 1) {
                            AnyView(KumoneDestinationView(destination: path[index]))
                        }
                    } else {
                        AnyView(EmptyView())
                    }
                } label: {
                    EmptyView()
                }
                .hidden()
            )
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
                KumoneDestinationView(destination: value)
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

// MARK: - Additional iOS 15 SwiftUI shims

enum CompatToolbarVisibility { case automatic, visible, hidden }

extension View {
    @ViewBuilder
    func compatToolbarBackgroundHiddenOrAutomaticForNavBar(_ hidden: Bool) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.toolbarBackground(hidden ? .hidden : .automatic, for: .navigationBar)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarBackgroundUltraThinMaterialForNavBar() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatToolbarVisibilityForNavBar(_ visibility: CompatToolbarVisibility) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            let native: Visibility = visibility == .hidden ? .hidden : (visibility == .visible ? .visible : .automatic)
            self.toolbar(native, for: .navigationBar)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatScrollIndicatorsNever() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.scrollIndicators(.never)
        } else {
            self
        }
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
    func compatContentTransitionOpacity() -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.contentTransition(.opacity)
        } else {
            self
        }
    }

    @ViewBuilder
    func compatContentTransitionOpacityOrIdentity(_ reduceMotion: Bool) -> some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            self.contentTransition(reduceMotion ? .identity : .opacity)
        } else {
            self
        }
    }
}


struct CompatAdaptiveLayout<Content: View>: View {
    let horizontal: Bool
    let gap: CGFloat
    let verticalSpacing: CGFloat
    let content: () -> Content

    init(horizontal: Bool, gap: CGFloat, verticalSpacing: CGFloat, @ViewBuilder content: @escaping () -> Content) {
        self.horizontal = horizontal
        self.gap = gap
        self.verticalSpacing = verticalSpacing
        self.content = content
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            let layout = horizontal
                ? AnyLayout(HStackLayout(spacing: gap))
                : AnyLayout(VStackLayout(spacing: verticalSpacing))
            layout { content() }
        } else if horizontal {
            HStack(spacing: gap) { content() }
        } else {
            VStack(spacing: verticalSpacing) { content() }
        }
    }
}

#if os(iOS)
struct CompatPhotosPickerItem: Equatable {
    let data: Data?

    func loadTransferable<T>(type: T.Type) async throws -> T? {
        data as? T
    }
}

struct CompatPhotosPicker<Label: View>: View {
    @Binding var selection: CompatPhotosPickerItem?
    let matching: PHPickerFilter
    let label: () -> Label
    @State private var presenting = false

    init(selection: Binding<CompatPhotosPickerItem?>, matching: PHPickerFilter = .images,
         @ViewBuilder label: @escaping () -> Label) {
        self._selection = selection
        self.matching = matching
        self.label = label
    }

    var body: some View {
        Button { presenting = true } label: { label() }
            .sheet(isPresented: $presenting) {
                CompatPHPickerSheet(filter: matching, selectionLimit: 1) { datas in
                    if let data = datas.first { selection = CompatPhotosPickerItem(data: data) }
                    presenting = false
                }
            }
    }
}

extension View {
    func compatPhotosPicker(isPresented: Binding<Bool>, selection: Binding<CompatPhotosPickerItem?>,
                            matching: PHPickerFilter = .images) -> some View {
        self.sheet(isPresented: isPresented) {
            CompatPHPickerSheet(filter: matching, selectionLimit: 1) { datas in
                if let data = datas.first { selection.wrappedValue = CompatPhotosPickerItem(data: data) }
                isPresented.wrappedValue = false
            }
        }
    }

    func compatPhotosPicker(isPresented: Binding<Bool>, selection: Binding<[CompatPhotosPickerItem]>,
                            maxSelectionCount: Int? = nil, matching: PHPickerFilter = .images) -> some View {
        self.sheet(isPresented: isPresented) {
            CompatPHPickerSheet(filter: matching, selectionLimit: maxSelectionCount ?? 0) { datas in
                selection.wrappedValue = datas.map { CompatPhotosPickerItem(data: $0) }
                isPresented.wrappedValue = false
            }
        }
    }
}
#endif


struct CompatExpandableTextField: View {
    let title: LocalizedStringKey
    @Binding var text: String
    let maxLines: Int

    init(_ title: LocalizedStringKey, text: Binding<String>, maxLines: Int) {
        self.title = title
        self._text = text
        self.maxLines = maxLines
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            TextField(title, text: $text, axis: .vertical).lineLimit(1...maxLines)
        } else {
            TextField(title, text: $text)
        }
    }
}


// MARK: - Generic hashable-path navigation (SettingsView)

struct CompatHashableNavigationStack<PathValue: Hashable, Root: View>: View {
    @Binding var path: [PathValue]
    let root: () -> Root
    let destination: (PathValue) -> AnyView

    init<DestinationView: View>(path: Binding<[PathValue]>, @ViewBuilder root: @escaping () -> Root,
                                @ViewBuilder destination: @escaping (PathValue) -> DestinationView) {
        self._path = path
        self.root = root
        self.destination = { AnyView(destination($0)) }
    }

    var body: some View {
        if #available(iOS 16.0, macOS 13.0, *) {
            NavigationStack(path: $path) {
                root().navigationDestination(for: PathValue.self) { destination($0) }
            }
        } else {
            #if os(iOS)
            NavigationView {
                CompatHashablePathNode(path: $path, index: 0, destination: destination) {
                    AnyView(root())
                }
            }
            .navigationViewStyle(.stack)
            #else
            root()
            #endif
        }
    }
}

private struct CompatHashablePathNode<PathValue: Hashable>: View {
    @Binding var path: [PathValue]
    let index: Int
    let destination: (PathValue) -> AnyView
    let content: () -> AnyView

    private var isActive: Binding<Bool> {
        Binding(
            get: { path.count > index },
            set: { active in
                if !active && path.count > index { path.removeSubrange(index...) }
            }
        )
    }

    var body: some View {
        content().background(
            NavigationLink(isActive: isActive) {
                if path.count > index {
                    CompatHashablePathNode(path: $path, index: index + 1, destination: destination) {
                        destination(path[index])
                    }
                } else {
                    AnyView(EmptyView())
                }
            } label: { EmptyView() }
            .hidden()
        )
    }
}
