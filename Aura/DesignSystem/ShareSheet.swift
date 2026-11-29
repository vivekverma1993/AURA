import SwiftUI
import UIKit

struct ShareItem: Identifiable { let id = UUID(); let url: URL }

struct ActivityView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

extension View {
    func shareSheet(item: Binding<ShareItem?>) -> some View {
        sheet(item: item) { ActivityView(url: $0.url).presentationDetents([.medium, .large]).ignoresSafeArea() }
    }
}
