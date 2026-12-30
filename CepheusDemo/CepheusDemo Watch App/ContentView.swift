import SwiftUI
import Cepheus

struct ContentView: View {
    @State private var note = ""
    @State private var password = ""

    var body: some View {
        NavigationStack {
            List {
                CepheusKeyboard("点此试用键盘", text: $note)
                CepheusKeyboard("试用密码输入", text: $password, isSecure: true)
                NavigationLink {
                    CepheusSettingsView()
                } label: {
                    Label("键盘设置", systemImage: "gear")
                }
                Text("轻点左下角，在「更多语言」中选择简体中文的拼音，输入 nihao 试试选词。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }
            .navigationTitle("Cepheus")
        }
    }
}
