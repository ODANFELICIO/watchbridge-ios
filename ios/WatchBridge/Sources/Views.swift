import SwiftUI
import PhotosUI

struct OnboardingView: View {
    @Binding var onboarded: Bool
    @Binding var watchModelRaw: String

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("WatchBridge").font(.largeTitle.bold())
                Text("O painel do seu relógio no iPhone, feito do zero com protocolos padrão. Qual é o seu relógio?")
                    .foregroundStyle(.secondary)
                ForEach(WatchModel.allCases) { model in
                    Button {
                        watchModelRaw = model.rawValue
                        onboarded = true
                    } label: {
                        HStack {
                            Image(systemName: "applewatch").font(.title2)
                            VStack(alignment: .leading) {
                                Text(model.title).font(.headline)
                                Text(model.guidance).font(.caption).foregroundStyle(.secondary).lineLimit(3)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("Sem conta Samsung, sem nuvem: seus dados ficam no iPhone e na sua rede.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding()
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView().tabItem { Label("Início", systemImage: "house") }
            ScanView().tabItem { Label("Buscar", systemImage: "dot.radiowaves.left.and.right") }
            SyncView().tabItem { Label("Sincronizar", systemImage: "arrow.triangle.2.circlepath") }
            HealthView().tabItem { Label("Saúde", systemImage: "heart") }
            SettingsView().tabItem { Label("Ajustes", systemImage: "gearshape") }
        }
    }
}

struct HomeView: View {
    @EnvironmentObject var ble: BLEManager
    @AppStorage("watchModel") private var watchModelRaw = WatchModel.watch4Plus.rawValue

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    connectionCard
                    HStack(spacing: 16) {
                        metricCard(icon: "battery.75percent", title: "Bateria",
                                   value: ble.batteryLevel.map { "\($0)%" } ?? "—")
                        metricCard(icon: "heart.fill", title: "Batimentos",
                                   value: ble.heartRate.map { "\($0) bpm" } ?? "—")
                    }
                    if ble.connected != nil {
                        Button { ble.ringWatch() } label: {
                            Label("Fazer o relógio tocar", systemImage: "bell.badge")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        Button(role: .destructive) { ble.disconnect() } label: {
                            Text("Desconectar").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                    guidanceCard
                }
                .padding()
            }
            .navigationTitle("WatchBridge")
        }
    }

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: ble.connected == nil ? "applewatch.slash" : "applewatch")
                    .font(.title)
                VStack(alignment: .leading) {
                    Text(ble.connected?.name ?? "Nenhum relógio conectado").font(.headline)
                    Text(ble.statusMessage).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            if let model = WatchModel(rawValue: watchModelRaw) {
                Text(model.title).font(.caption).padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.thinMaterial, in: Capsule())
            }
            if !ble.deviceInfo.isEmpty {
                ForEach(ble.deviceInfo.sorted(by: { $0.key < $1.key }), id: \.key) { k, v in
                    HStack { Text(k).foregroundStyle(.secondary); Spacer(); Text(v) }.font(.caption)
                }
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }

    private func metricCard(icon: String, title: String, value: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).font(.title2)
            Text(value).font(.title3.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }

    private var guidanceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Para receber notificações e chamadas", systemImage: "bell")
                .font(.headline)
            Text("1. No relógio, abra o app companheiro WatchBridge.\n2. Toque em “Conectar ao iPhone”.\n3. No iPhone, aceite o pareamento e permita as notificações.\n4. Peça uma mensagem de teste para alguém.")
                .font(.callout).foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

struct ScanView: View {
    @EnvironmentObject var ble: BLEManager

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(ble.scanning ? "Parar busca" : "Buscar relógios") {
                        if ble.scanning { ble.stopScan() } else { ble.startScan() }
                    }
                    Text(ble.statusMessage).font(.caption).foregroundStyle(.secondary)
                }
                Section("Aparelhos próximos") {
                    if ble.devices.isEmpty {
                        Text("Nenhum aparelho ainda. Deixe o relógio perto e desbloqueado.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(ble.devices) { device in
                        HStack {
                            Image(systemName: device.looksLikeWatch ? "applewatch" : "dot.radiowaves.left.and.right")
                            VStack(alignment: .leading) {
                                Text(device.name).font(.headline)
                                Text("Sinal \(device.rssi) dBm").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if ble.connected?.id == device.id {
                                Text("Conectado").font(.caption).foregroundStyle(.green)
                            } else {
                                Button("Conectar") { ble.connect(to: device) }.buttonStyle(.bordered)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Buscar")
        }
    }
}

struct SyncView: View {
    @EnvironmentObject var server: LocalSyncServer
    @State private var pickerItems: [PhotosPickerItem] = []

    var body: some View {
        NavigationStack {
            List {
                Section("Servidor local") {
                    Toggle("Ligar sincronização", isOn: Binding(
                        get: { server.isRunning },
                        set: { $0 ? server.start() : server.stop() }))
                    Text(server.addressText).font(.callout.monospaced())
                    Text("Digite esse endereço no app do relógio. iPhone e relógio no mesmo Wi-Fi.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("Último pedido: \(server.lastRequest)").font(.caption).foregroundStyle(.secondary)
                }
                Section("Contatos") {
                    if server.contactsAuthorized {
                        Label("Contatos liberados para o relógio", systemImage: "checkmark.circle")
                    } else {
                        Button("Permitir contatos") { server.requestContacts() }
                    }
                }
                Section("Imagens para o relógio") {
                    PhotosPicker(selection: $pickerItems, matching: .images) {
                        Label("Escolher imagens", systemImage: "photo.on.rectangle")
                    }
                    Text("\(server.sharedImages.count) imagem(ns) pronta(s) para baixar.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Sincronizar")
            .onChange(of: pickerItems) { _, items in
                Task {
                    var datas: [Data] = []
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self) { datas.append(data) }
                    }
                    await MainActor.run { server.sharedImages = datas }
                }
            }
        }
    }
}

struct HealthView: View {
    @EnvironmentObject var health: HealthBridge
    @EnvironmentObject var ble: BLEManager

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if health.authorized {
                        Label("Apple Saúde liberado", systemImage: "checkmark.circle")
                    } else {
                        Button("Permitir Apple Saúde") { health.requestAuthorization() }
                    }
                    Toggle("Gravar batimentos do relógio", isOn: $health.saveHeartRate)
                }
                Section("Agora") {
                    HStack {
                        Image(systemName: "heart.fill").foregroundStyle(.red)
                        Text(ble.heartRate.map { "\($0) bpm" } ?? "Sem leitura — conecte um relógio que exponha batimentos.")
                    }
                }
                Section("Leituras recentes") {
                    ForEach(health.samples) { s in
                        HStack { Text("\(s.bpm) bpm"); Spacer(); Text(s.date.formatted(date: .omitted, time: .shortened)).foregroundStyle(.secondary) }
                    }
                }
            }
            .navigationTitle("Saúde")
            .onAppear { ble.onHeartRate = { health.record(bpm: $0) } }
        }
    }
}

struct SettingsView: View {
    @AppStorage("watchModel") private var watchModelRaw = WatchModel.watch4Plus.rawValue
    @AppStorage("onboarded") private var onboarded = true

    var body: some View {
        NavigationStack {
            List {
                Section("Meu relógio") {
                    Picker("Modelo", selection: $watchModelRaw) {
                        ForEach(WatchModel.allCases) { m in Text(m.title).tag(m.rawValue) }
                    }
                    if let m = WatchModel(rawValue: watchModelRaw) {
                        Text(m.guidance).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section("O que este app não faz") {
                    Text("Mostradores, apps do relógio, firmware e conta Samsung usam protocolo fechado da Samsung/Google e ficam fora desta versão. A configuração inicial de um Watch4 em diante continua pedindo um Android uma vez.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section {
                    Button("Refazer tela inicial") { onboarded = false }
                }
                Section("Sobre") {
                    Text("WatchBridge 1.0 — projeto independente, sem afiliação com a Samsung. Feito com protocolos Bluetooth padrão (bateria, batimentos, ANCS, AMS, HFP).")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Ajustes")
        }
    }
}
