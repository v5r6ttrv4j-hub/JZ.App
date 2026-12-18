import SwiftUI

struct LogoView: View {
    var size: CGFloat = 96
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24)
                .fill(LinearGradient(colors: [Color(red: 0.42, green: 0.20, blue: 0.95),
                                              Color(red: 0.95, green: 0.25, blue: 0.55)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            Text("JZ")
                .font(.system(size: size * 0.46, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
    }
}

struct ContentView: View {
    @State private var link = ""
    @State private var loading = false
    @State private var message = ""
    @State private var success = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer(minLength: 20)
            LogoView()
            Text("JZ")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
            Text("حمّل مقاطع تيك توك وستوريات انستا وسناب")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            HStack {
                TextField("الصق الرابط هنا", text: $link)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(.leading, 4)
                Button {
                    if let s = UIPasteboard.general.string { link = s }
                } label: {
                    Image(systemName: "doc.on.clipboard")
                }
            }
            .padding()
            .background(Color.white.opacity(0.08))
            .cornerRadius(14)

            Button {
                Task { await start() }
            } label: {
                HStack {
                    if loading { ProgressView().tint(.white) }
                    Text(loading ? "جاري التحميل..." : "تحميل")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(LinearGradient(colors: [Color(red: 0.42, green: 0.20, blue: 0.95),
                                                    Color(red: 0.95, green: 0.25, blue: 0.55)],
                                           startPoint: .leading, endPoint: .trailing))
                .foregroundColor(.white)
                .cornerRadius(14)
            }
            .disabled(loading || link.isEmpty)
            .opacity(link.isEmpty ? 0.5 : 1)

            if !message.isEmpty {
                Text(message)
                    .font(.callout)
                    .foregroundColor(success ? .green : .red)
                    .multilineTextAlignment(.center)
            }

            Spacer()
            Text("© JZ")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        .padding(24)
        .environment(\.layoutDirection, .rightToLeft)
    }

    func start() async {
        loading = true
        message = ""
        defer { loading = false }
        do {
            let direct = try await Downloader.resolve(link)
            try await Downloader.downloadAndSave(direct)
            success = true
            message = "تم الحفظ في الاستوديو ✅"
            link = ""
        } catch {
            success = false
            message = (error as? LocalizedError)?.errorDescription ?? "صار خطأ، حاول مرة ثانية"
        }
    }
}
