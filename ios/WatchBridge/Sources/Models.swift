import Foundation
import CoreBluetooth

enum WatchModel: String, CaseIterable, Identifiable {
    case tizenOld = "tizenOld"     // Galaxy Watch 2018, Active, Active2, Watch3, Gear
    case watch4Plus = "watch4Plus" // Watch4/5/6/7/8, FE, Ultra (Wear OS)
    case buds = "buds"
    case other = "other"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tizenOld: return "Galaxy Watch antigo (2018–Watch3)"
        case .watch4Plus: return "Galaxy Watch4 em diante"
        case .buds: return "Galaxy Buds"
        case .other: return "Outro aparelho"
        }
    }

    var guidance: String {
        switch self {
        case .tizenOld:
            return "Seu modelo tem app oficial antigo da Samsung para iOS. Este app complementa com painel BLE e Apple Saúde, mas o oficial continua sendo o caminho principal."
        case .watch4Plus:
            return "Modelos Wear OS não pareiam oficialmente com iPhone. A configuração inicial pede um Android uma vez; depois, notificações e chamadas chegam pelo app companheiro no relógio (ANCS/HFP)."
        case .buds:
            return "Fones aparecem como dispositivos Bluetooth comuns. Bateria e infos aparecem aqui quando o fone expõe os serviços padrão."
        case .other:
            return "Qualquer aparelho BLE pode ser inspecionado: bateria, infos e batimentos aparecem se ele expuser os serviços padrão."
        }
    }
}

struct DiscoveredDevice: Identifiable {
    let id: UUID
    let name: String
    var rssi: Int
    var peripheral: CBPeripheral

    var looksLikeWatch: Bool {
        let n = name.lowercased()
        return n.contains("galaxy") || n.contains("watch") || n.contains("sm-") || n.contains("gear")
    }
}

struct HeartSample: Identifiable {
    let id = UUID()
    let bpm: Int
    let date: Date
}
