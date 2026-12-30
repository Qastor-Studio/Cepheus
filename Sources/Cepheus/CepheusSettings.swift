//
//  CepheusSettings.swift
//
//
//  Created by 雷美淳 on 2024/5/15.
//

import SwiftUI

public struct CepheusSettingsView: View {
    public let CepheusVersion = "5.0.0"
    public init() {}
    @AppStorage(ChoiceMemory.key) private var remember = ChoiceMemory.initial
    @AppStorage("CepheusSaveWhenDismissed") private var save = false

    public var body: some View {
        List {
            VStack {
                Text(verbatim: "Cepheus").font(.title2.bold())
                Text(verbatim: "By Serene Garden")
                Text(verbatim: CepheusVersion).monospacedDigit()
            }
            .font(.caption)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            Section {
                Toggle(isOn: Binding(get: { remember }, set: { enabled in
                    if enabled { remember = true }
                    else { ChoiceMemory.disable(in: .standard) }
                })) {
                    CepheusLabel(key: "Keyboard.remember", icon: "clock")
                }
            } footer: {
                Text("Keyboard.remember.footer", bundle: .module)
            }
            Toggle(isOn: $save) {
                CepheusLabel(key: "Cepheus.about.settings.save-edits-when-dismiss", icon: "square.and.arrow.down")
            }
            NavigationLink { CepheusCreditView() } label: {
                CepheusLabel(key: "Cepheus.about.credits", icon: "fleuron")
            }
        }
    }
}

struct CepheusLabel: View {
    let key: LocalizedStringKey
    let icon: String

    var body: some View {
        Label { Text(key, bundle: .module) } icon: { Image(systemName: icon).foregroundStyle(.tint) }
    }
}

public struct CepheusCreditView: View {
    @State private var showsSource: Bool

    public init(CaptainLogLinkIsDisplaying: Bool = false) {
        _showsSource = State(initialValue: CaptainLogLinkIsDisplaying)
    }

    public var body: some View {
        List {
            Section {
                Text(verbatim: "ThreeManager785")
                Text(verbatim: "WindowsMEMZ")
                Button { showsSource.toggle() } label: {
                    VStack(alignment: .leading) {
                        Text(verbatim: "CaptainLog")
                        if showsSource {
                            Text(verbatim: "转自船长日志, 本文链接地址: http://www.cslog.cn/Content/word-frequency-list-of-chinese/")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } footer: {
                Text(verbatim: "https://github.com/Serene-Garden/Cepheus")
            }
        }
    }
}
