import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Scope {
    id: root

    property bool shuttingDown: false
    property string errorText: ""
    property string pulseError: ""
    property bool pulseRefreshQueued: false
    property var cards: []
    property var pulseSinks: []
    property var pulseSources: []
    property var commandQueue: []

    readonly property var allNodes: Pipewire.nodes.values ?? []
    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property var defaultSource: Pipewire.defaultAudioSource
    readonly property var linkGroups: Pipewire.linkGroups.values ?? []

    // Backwards-compatible default-output API used by the bar, control center and IPC.
    readonly property var sink: root.defaultSink
    readonly property var audio: root.sink && root.sink.audio ? root.sink.audio : null
    readonly property bool available: root.defaultSink !== null && root.audio !== null
    readonly property bool muted: root.audio ? root.audio.muted === true : false
    readonly property real volume: root.audio ? Number(root.audio.volume) || 0 : 0
    readonly property int percent: root.nodePercent(root.defaultSink)
    readonly property string sinkName: root.defaultSink
        ? String(root.defaultSink.description || root.defaultSink.nickname
            || root.defaultSink.name || "") : ""

    readonly property var outputs: {
        const result = []
        const nodes = Pipewire.nodes.values ?? []
        for (let index = 0; index < nodes.length; ++index) {
            const node = nodes[index]
            if (root.isOutputDevice(node)) result.push(node)
        }
        result.sort((first, second) => first.id - second.id)
        return result
    }
    readonly property var inputs: {
        const result = []
        const nodes = Pipewire.nodes.values ?? []
        for (let index = 0; index < nodes.length; ++index) {
            const node = nodes[index]
            if (root.isInputDevice(node)) result.push(node)
        }
        result.sort((first, second) => first.id - second.id)
        return result
    }
    readonly property var playbackStreams: root.collectStreams("Stream/Output/Audio")
    readonly property var recordStreams: root.collectStreams("Stream/Input/Audio")
    readonly property var streams: root.playbackStreams.concat(root.recordStreams)

    readonly property string activeOutputKind: root.outputKind(root.defaultSink)
    readonly property string activeOutputIcon: root.outputIcon(root.defaultSink)
    readonly property string activeOutputLabel: root.outputDisplayName(root.defaultSink)
    readonly property string activeOutputPort: root.sinkPortInfo(root.defaultSink)
        ? root.sinkPortInfo(root.defaultSink).name : ""

    readonly property string barIcon: {
        if (!root.available) return "volume-x"
        const headphones = root.activeOutputKind === "headphones"
        if (root.muted || root.percent === 0)
            return headphones ? "headphones-off" : "volume-x"
        if (headphones) return "headphones"
        if (root.percent <= 33) return "volume"
        if (root.percent <= 66) return "volume-1"
        return "volume-2"
    }

    property int pendingOutputId: -1
    property int pendingSourceId: -1

    function properties(node: var): var {
        return node && node.properties ? node.properties : ({})
    }

    function nodeClass(node: var): string {
        return String(root.properties(node)["media.class"] ?? "")
    }

    function nodePercent(node: var): int {
        if (!node || !node.audio) return 0
        const value = Number(node.audio.volume)
        if (!Number.isFinite(value)) return 0
        return Math.round(Math.max(0, Math.min(1, value)) * 100)
    }

    function nodeMuted(node: var): bool {
        return !!(node && node.audio && node.audio.muted === true)
    }

    function isMonitorNode(node: var): bool {
        if (!node) return true
        const name = String(node.name ?? "").toLowerCase()
        const props = root.properties(node)
        if (name.endsWith(".monitor")) return true
        if (String(props["device.class"] ?? "").toLowerCase() === "monitor") return true
        return root.nodeClass(node).toLowerCase().includes("monitor")
    }

    function isOutputDevice(node: var): bool {
        return !!node && node.audio !== null && node.audio !== undefined
            && !node.isStream && node.isSink && root.nodeClass(node) === "Audio/Sink"
    }

    function isInputDevice(node: var): bool {
        return !!node && node.audio !== null && node.audio !== undefined
            && !node.isStream && !node.isSink && root.nodeClass(node) === "Audio/Source"
            && !root.isMonitorNode(node)
    }

    function collectStreams(className: string): var {
        const result = []
        const nodes = Pipewire.nodes.values ?? []
        for (let index = 0; index < nodes.length; ++index) {
            const node = nodes[index]
            if (!node || !node.audio || !node.isStream) continue
            if (root.nodeClass(node) !== className) continue
            result.push(node)
        }
        result.sort((first, second) => first.id - second.id)
        return result
    }

    function isPlaybackStream(node: var): bool {
        return !!node && root.nodeClass(node) === "Stream/Output/Audio"
    }

    function isRecordStream(node: var): bool {
        return !!node && root.nodeClass(node) === "Stream/Input/Audio"
    }

    function streamDisplayName(node: var): string {
        if (!node) return ""
        const props = root.properties(node)
        return String(props["application.name"] || node.description
            || node.nickname || node.name || "Приложение")
    }

    function streamAppId(node: var): string {
        if (!node) return ""
        const props = root.properties(node)
        return String(props["application.process.binary"]
            || props["application.name"] || node.name || "")
    }

    function streamIconName(node: var): string {
        if (!node) return ""
        const props = root.properties(node)
        return String(props["application.icon-name"] || props["window.icon_name"] || "")
    }

    function streamSerial(node: var): string {
        if (!node) return ""
        const props = root.properties(node)
        return String(props["object.serial"] || props["object.id"] || node.id)
    }

    function streamTargetNode(stream: var): var {
        if (!stream) return null
        const targets = root.isPlaybackStream(stream) ? root.outputs : root.inputs
        for (let index = 0; index < root.linkGroups.length; ++index) {
            const group = root.linkGroups[index]
            if (!group || !group.source || !group.target) continue
            const peer = root.isPlaybackStream(stream)
                ? (group.source.id === stream.id ? group.target : null)
                : (group.target.id === stream.id ? group.source : null)
            if (!peer) continue
            if (targets.some(node => node.id === peer.id)) return peer
        }
        return null
    }

    function streamTargetName(stream: var): string {
        const target = root.streamTargetNode(stream)
        return target ? String(target.name) : ""
    }

    function sinkInfo(node: var): var {
        if (!node) return null
        return root.pulseSinks.find(item => item.name === node.name) ?? null
    }

    function sourceInfo(node: var): var {
        if (!node) return null
        return root.pulseSources.find(item => item.name === node.name) ?? null
    }

    function portInfoFromEntry(entry: var): var {
        if (!entry) return null
        const active = String(entry.activePort || "")
        if (!active) return null
        const ports = Array.isArray(entry.ports) ? entry.ports : []
        const found = ports.find(port => port && port.name === active)
        return found ?? { name: active, description: active, type: "", availability: "" }
    }

    function sinkPortInfo(node: var): var {
        return root.portInfoFromEntry(root.sinkInfo(node))
    }

    function sourcePortInfo(node: var): var {
        return root.portInfoFromEntry(root.sourceInfo(node))
    }

    function isBluetoothNode(node: var): bool {
        if (!node) return false
        const props = root.properties(node)
        const name = String(node.name ?? "").toLowerCase()
        if (String(props["device.bus"] ?? "").toLowerCase() === "bluetooth") return true
        if (String(props["device.api"] ?? "").toLowerCase() === "bluez5") return true
        if (props["api.bluez5.address"] !== undefined || props["api.bluez5.path"] !== undefined)
            return true
        if (name.startsWith("bluez_output") || name.startsWith("bluez_input")) return true
        const entry = root.sinkInfo(node) ?? root.sourceInfo(node)
        if (entry && entry.properties) {
            const deviceName = String(entry.properties["device.name"] ?? "")
            if (deviceName.startsWith("bluez_card.")) return true
        }
        return false
    }

    function isInternalNode(node: var): bool {
        if (!node) return false
        const props = root.properties(node)
        const bus = String(props["device.bus"] ?? "").toLowerCase()
        const name = String(node.name ?? "").toLowerCase()
        return bus === "pci" || bus === "platform" || name.startsWith("alsa_")
    }

    function outputKind(node: var): string {
        if (!node) return "none"
        if (root.isBluetoothNode(node)) {
            const info = root.sinkPortInfo(node)
            const entry = root.sinkInfo(node)
            const port = info ? info : null
            const portText = String((port && (port.name + " " + port.description + " " + port.type)) || "").toLowerCase()
            const icon = String(root.properties(node)["device.icon_name"] ?? "").toLowerCase()
            if (icon.includes("headphone") || icon.includes("headset")
                || portText.includes("headphone") || portText.includes("headset")
                || (entry && entry.activePort === "headset-output")) return "headphones"
            return "bluetooth"
        }
        const props = root.properties(node)
        const icon = String(props["device.icon_name"] || props["device.icon-name"] || "").toLowerCase()
        const bus = String(props["device.bus"] ?? "").toLowerCase()
        const api = String(props["device.api"] ?? "").toLowerCase()
        const name = String(node.name ?? "").toLowerCase()
        const profile = String(props["device.profile.name"] || props["device.profile.description"] || "").toLowerCase()
        const port = root.sinkPortInfo(node)
        const portName = String(port ? port.name : "").toLowerCase()
        const portDescription = String(port ? port.description : "").toLowerCase()
        const portType = String(port ? port.type : "").toLowerCase()
        const headphones = icon.includes("headphone") || icon.includes("headset")
            || portType.includes("headphone") || portType.includes("headset")
            || portName.includes("headphone") || portName.includes("headset")
            || portDescription.includes("headphone") || portDescription.includes("headset")
            || profile.includes("headphone") || profile.includes("headset")
            || name.includes("headphone") || name.includes("headset")
        if (headphones) return "headphones"
        if (portType.includes("hdmi") || portName.includes("hdmi")
            || name.includes("hdmi") || icon.includes("video") || icon.includes("hdmi")
            || profile.includes("hdmi")) return "hdmi"
        if (bus === "usb" || api === "usb" || icon.includes("usb") || name.includes("usb"))
            return "usb"
        if (icon.includes("speaker") || portType.includes("speaker")
            || portName.includes("speaker") || portDescription.includes("speaker")
            || name.includes("speaker") || profile.includes("speaker")) return "speakers"
        return "other"
    }

    function outputDisplayName(node: var): string {
        if (!node) return "Аудиовыход"
        const kind = root.outputKind(node)
        const bluetooth = root.isBluetoothNode(node)
        if (kind === "headphones")
            return bluetooth ? "Bluetooth-наушники" : "Проводные наушники"
        if (kind === "speakers") return "Встроенные динамики"
        if (kind === "hdmi") return "HDMI / DisplayPort"
        if (kind === "usb") return String(node.description || node.nickname || "USB-аудиоустройство")
        if (kind === "bluetooth") return String(node.description || "Bluetooth-аудио")
        return String(node.description || node.nickname || node.name || "Аудиоустройство")
    }

    function outputIcon(node: var): string {
        if (!node) return "volume-2"
        const kind = root.outputKind(node)
        if (kind === "headphones") return "headphones"
        if (kind === "hdmi") return "device-tv"
        if (kind === "usb") return "device-usb"
        if (kind === "bluetooth" || kind === "speakers") return "device-speaker"
        return "volume-2"
    }

    function inputKind(node: var): string {
        if (!node) return "none"
        if (root.isMonitorNode(node)) return "monitor"
        const name = String(node.name ?? "").toLowerCase()
        const props = root.properties(node)
        const icon = String(props["device.icon_name"] || props["device.icon-name"] || "").toLowerCase()
        const port = root.sourcePortInfo(node)
        const portText = String((port && (port.type + " " + port.description)) || "").toLowerCase()
        const bluetooth = root.isBluetoothNode(node)
        if (bluetooth) {
            if (icon.includes("headphone") || icon.includes("headset")
                || portText.includes("headphone") || portText.includes("headset")
                || name.startsWith("bluez_input")) return "headset"
            return "bluetooth"
        }
        if (icon.includes("headphone") || icon.includes("headset")
            || portText.includes("headphone") || portText.includes("headset")) return "headset"
        return "microphone"
    }

    function inputDisplayName(node: var): string {
        if (!node) return "Микрофон"
        const kind = root.inputKind(node)
        const description = String(node.description || node.nickname || node.name || "Микрофон")
        const lower = description.toLowerCase()
        if (kind === "headset") return "Микрофон гарнитуры"
        if (kind === "monitor") return "Монитор " + description.replace(/^Monitor of\s*/i, "")
        if (kind === "microphone" && root.isInternalNode(node)) {
            if (lower.includes("stereo")) return "Встроенный стерео-микрофон"
            if (lower.includes("digital")) return "Встроенный цифровой микрофон"
            return "Встроенный микрофон"
        }
        if (root.isBluetoothNode(node)) return "Bluetooth-микрофон"
        return description
    }

    function inputIcon(node: var): string {
        if (!node) return "microphone"
        const kind = root.inputKind(node)
        if (kind === "headset") return "headphones"
        if (kind === "monitor") return "device-speaker"
        if (kind === "bluetooth") return "bluetooth"
        return "microphone"
    }

    function setNodeVolume(node: var, percent: real): void {
        if (!node || !node.audio) return
        const clamped = Math.max(0, Math.min(100, Number(percent)))
        if (!Number.isFinite(clamped)) return
        node.audio.volume = clamped / 100
    }

    function setNodeMuted(node: var, value: bool): void {
        if (node && node.audio) node.audio.muted = value
    }

    function toggleNodeMuted(node: var): void {
        if (!node || !node.audio) return
        node.audio.muted = !node.audio.muted
    }

    // Legacy default-output controls.
    function setPercent(value: int): void {
        if (!root.available) return
        const clamped = Math.max(0, Math.min(100, Math.round(Number(value))))
        root.setNodeVolume(root.defaultSink, clamped)
        if (clamped > 0 && root.muted) root.setNodeMuted(root.defaultSink, false)
    }

    function setMuted(value: bool): void {
        if (root.available) root.setNodeMuted(root.defaultSink, value)
    }

    function toggleMuted(): void {
        if (root.available) root.toggleNodeMuted(root.defaultSink)
    }

    function selectOutput(node: var): void {
        if (!node) return
        root.errorText = ""
        root.pendingOutputId = node.id
        Pipewire.preferredDefaultAudioSink = node
        verifyDefaultsTimer.restart()
    }

    function selectInput(node: var): void {
        if (!node) return
        root.errorText = ""
        root.pendingSourceId = node.id
        Pipewire.preferredDefaultAudioSource = node
        verifyDefaultsTimer.restart()
    }

    function settleDefault(actual: var, isOutput: bool): void {
        const pending = isOutput ? root.pendingOutputId : root.pendingSourceId
        if (pending < 0) return
        if (actual && actual.id === pending) {
            if (isOutput) root.pendingOutputId = -1
            else root.pendingSourceId = -1
            root.errorText = ""
        }
    }

    function verifyDefaults(): void {
        if (root.pendingOutputId >= 0) {
            const actual = Pipewire.defaultAudioSink
            if (!actual || actual.id !== root.pendingOutputId) {
                root.errorText = "Не удалось переключить устройство вывода"
                if (actual) Pipewire.preferredDefaultAudioSink = actual
            }
            root.pendingOutputId = -1
        }
        if (root.pendingSourceId >= 0) {
            const actual = Pipewire.defaultAudioSource
            if (!actual || actual.id !== root.pendingSourceId) {
                root.errorText = "Не удалось переключить источник записи"
                if (actual) Pipewire.preferredDefaultAudioSource = actual
            }
            root.pendingSourceId = -1
        }
    }

    function moveStream(stream: var, target: var): void {
        if (!stream || !target) return
        if (root.isPlaybackStream(stream))
            root.enqueueCommand(["move-sink-input", root.streamSerial(stream), String(target.name)])
        else if (root.isRecordStream(stream))
            root.enqueueCommand(["move-source-output", root.streamSerial(stream), String(target.name)])
    }

    function friendlyCardName(card: var): string {
        const props = card && card.properties ? card.properties : ({})
        const description = String(props["device.description"] || props["device.alias"]
            || props["device.nick"] || card.name || "")
        const api = String(props["device.api"] ?? "").toLowerCase()
        const bus = String(props["device.bus"] ?? "").toLowerCase()
        if (api === "bluez5" || bus === "bluetooth")
            return String(props["device.alias"] || description || "Bluetooth-аудио")
        if (description.toLowerCase().includes("hdmi"))
            return "HDMI / DisplayPort"
        if (root.cardIsBluetooth(card) === false && String(card.name ?? "").includes("pci")
            && description.toLowerCase().includes("audio controller"))
            return "Встроенное аудио"
        return description || String(card.name || "Звуковая карта")
    }

    function cardIsBluetooth(card: var): bool {
        if (!card) return false
        const props = card.properties ?? {}
        return String(props["device.api"] ?? "").toLowerCase() === "bluez5"
            || String(props["device.bus"] ?? "").toLowerCase() === "bluetooth"
    }

    function cardIcon(card: var): string {
        if (root.cardIsBluetooth(card)) return "headphones"
        const props = card && card.properties ? card.properties : ({})
        if (String(card.name ?? "").includes("HDMI")) return "device-tv"
        if (String(props["device.description"] || "").toLowerCase().includes("hdmi"))
            return "device-tv"
        return "device-speaker"
    }

    function profileLabel(key: string, description: string): string {
        const raw = String(description || key || "")
        const profile = String(key || "")
        if (profile === "off") return "Выключено"
        if (profile === "pro-audio") return "Pro Audio"
        const codecMatch = raw.match(/codec\s+([^)]+)\)/i)
        const codec = codecMatch
            ? codecMatch[1].trim().toUpperCase().replace("MSBC", "mSBC")
            : ""
        if (/a2dp/i.test(raw) || profile.startsWith("a2dp"))
            return "A2DP · " + (codec || "SBC")
        if (/headset head unit|hsp\/hfp/i.test(raw) || profile.startsWith("headset-head-unit"))
            return "HSP/HFP · " + (codec || "CVSD")
        if (/^play hifi/i.test(raw)) {
            const lower = raw.toLowerCase()
            if (lower.includes("headphones")) return "Hi-Fi · наушники"
            if (lower.includes("speaker")) return "Hi-Fi · динамики"
            return "Hi-Fi"
        }
        return raw
    }

    function portLabel(description: string, fallback: string): string {
        const raw = String(description || fallback || "")
        const lower = raw.toLowerCase()
        if (lower === "speaker") return "Динамики"
        if (lower === "headphones") return "Наушники"
        if (lower === "headset") return "Гарнитура"
        if (lower === "handsfree") return "Гарнитура (HFP)"
        if (lower === "digital microphone") return "Цифровой микрофон"
        if (lower === "stereo microphone") return "Стерео-микрофон"
        if (lower === "microphone") return "Микрофон"
        if (lower.startsWith("hdmi / displayport") || lower.startsWith("hdmi/dp"))
            return raw.replace(/Output$/i, "").replace(/\s+$/, "")
        return raw
    }

    function portDirection(key: string, info: var): string {
        const lower = key.toLowerCase()
        const description = String(info && info.description || "").toLowerCase()
        const type = String(info && info.type || "").toLowerCase()
        if (key.startsWith("[In]") || lower.includes("input") || type.includes("mic")
            || type.includes("headset") && lower.includes("input")
            || description.includes("microphone")) return "input"
        return "output"
    }

    function parseCards(text: string): void {
        const data = root.parseJson(text)
        if (!Array.isArray(data)) return
        const result = []
        for (let index = 0; index < data.length; ++index) {
            const raw = data[index]
            if (!raw || !raw.name) continue
            const props = raw.properties ?? {}
            const activeProfile = String(raw.active_profile ?? "")
            const profiles = []
            const rawProfiles = raw.profiles ?? {}
            for (const key of Object.keys(rawProfiles)) {
                const info = rawProfiles[key] ?? {}
                if (info.available === false && key !== activeProfile) continue
                profiles.push({
                    value: key,
                    label: root.profileLabel(key, String(info.description || key))
                })
            }
            const ports = []
            const rawPorts = raw.ports ?? {}
            for (const key of Object.keys(rawPorts)) {
                const info = rawPorts[key] ?? {}
                const availability = String(info.availability ?? "")
                if (availability === "not available") continue
                ports.push({
                    name: key,
                    label: root.portLabel(String(info.description || ""), key),
                    type: String(info.type || ""),
                    availability: availability,
                    direction: root.portDirection(key, info),
                    profiles: Array.isArray(info.profiles) ? info.profiles.slice() : []
                })
            }
            result.push({
                index: raw.index,
                name: String(raw.name),
                label: root.friendlyCardName(raw),
                icon: root.cardIcon(raw),
                activeProfile: activeProfile,
                profiles: profiles,
                ports: ports,
                properties: props
            })
        }
        root.cards = result
    }

    function parseSinks(text: string): void {
        const data = root.parseJson(text)
        if (!Array.isArray(data)) return
        root.pulseSinks = data.map(item => ({
            index: item.index,
            name: String(item.name ?? ""),
            description: String(item.description ?? ""),
            activePort: String(item.active_port ?? ""),
            ports: Array.isArray(item.ports) ? item.ports : [],
            properties: item.properties ?? {}
        }))
    }

    function parseSources(text: string): void {
        const data = root.parseJson(text)
        if (!Array.isArray(data)) return
        const result = []
        for (let index = 0; index < data.length; ++index) {
            const item = data[index]
            if (!item) continue
            const name = String(item.name ?? "")
            if (name.endsWith(".monitor")) continue
            result.push({
                index: item.index,
                name: name,
                description: String(item.description ?? ""),
                activePort: String(item.active_port ?? ""),
                ports: Array.isArray(item.ports) ? item.ports : [],
                properties: item.properties ?? {}
            })
        }
        root.pulseSources = result
    }

    function parseJson(text: string): var {
        const source = String(text || "")
        if (source.trim().length === 0) return null
        try {
            return JSON.parse(source)
        } catch (error) {
            console.warn("Forma audio: invalid JSON from pactl:", error)
            return null
        }
    }

    function endpointBelongsToCard(endpoint: var, cardName: string): bool {
        return !!endpoint && endpoint.properties
            && String(endpoint.properties["device.name"] ?? "") === cardName
    }

    function cardPorts(card: var, direction: string): var {
        const result = []
        if (!card) return result
        // Bluetooth routing is driven by card profiles (A2DP/HFP and codecs);
        // WirePlumber exposes a single synthetic port per profile there.
        if (root.cardIsBluetooth(card)) return result
        const endpoints = direction === "output" ? root.pulseSinks : root.pulseSources
        for (let index = 0; index < (card.ports || []).length; ++index) {
            const port = card.ports[index]
            if (!port || port.direction !== direction) continue
            if (port.availability === "not available") continue
            if (card.activeProfile && port.profiles.length > 0
                && !port.profiles.includes(card.activeProfile)) continue
            const supported = endpoints.some(endpoint => {
                if (!root.endpointBelongsToCard(endpoint, card.name)) return false
                const ports = Array.isArray(endpoint.ports) ? endpoint.ports : []
                return ports.some(item => item && item.name === port.name
                    && String(item.availability ?? "") !== "not available")
            })
            if (!supported) continue
            result.push({ value: port.name, label: port.label })
        }
        return result
    }

    function cardActivePort(card: var, direction: string): string {
        if (!card) return ""
        const options = root.cardPorts(card, direction)
        if (options.length === 0) return ""
        const names = options.map(option => option.value)
        const endpoints = direction === "output" ? root.pulseSinks : root.pulseSources
        for (let index = 0; index < endpoints.length; ++index) {
            const endpoint = endpoints[index]
            if (!root.endpointBelongsToCard(endpoint, card.name)) continue
            if (endpoint.activePort && names.includes(endpoint.activePort))
                return endpoint.activePort
        }
        return options.length === 1 ? options[0].value : ""
    }

    function setCardProfile(cardName: string, profile: string): void {
        if (!cardName || !profile) return
        root.errorText = ""
        root.enqueueCommand(["set-card-profile", cardName, profile])
    }

    function setCardPort(card: var, direction: string, portName: string): void {
        if (!card || !portName) return
        root.errorText = ""
        const endpoints = direction === "output" ? root.pulseSinks : root.pulseSources
        for (let index = 0; index < endpoints.length; ++index) {
            const endpoint = endpoints[index]
            if (!root.endpointBelongsToCard(endpoint, card.name)) continue
            const ports = Array.isArray(endpoint.ports) ? endpoint.ports : []
            if (!ports.some(port => port && port.name === portName)) continue
            const command = direction === "output" ? "set-sink-port" : "set-source-port"
            root.enqueueCommand([command, endpoint.name, portName])
            return
        }
        root.errorText = "Порт недоступен для выбранного устройства"
    }

    function enqueueCommand(args: var): void {
        if (!Array.isArray(args) || args.length === 0) return
        const next = root.commandQueue.slice()
        next.push(args)
        root.commandQueue = next
        root.pumpCommands()
    }

    function pumpCommands(): void {
        if (commandProcess.running) return
        if (root.commandQueue.length === 0) return
        const next = root.commandQueue.slice()
        const args = next.shift()
        root.commandQueue = next
        commandProcess.errorText = ""
        commandProcess.command = ["pactl"].concat(args)
        commandProcess.running = true
    }

    function pulseProcessesRunning(): bool {
        return cardsProcess.running || sinksProcess.running || sourcesProcess.running
    }

    function refreshPulse(): void {
        if (root.shuttingDown) return
        if (root.pulseProcessesRunning()) {
            root.pulseRefreshQueued = true
            return
        }
        root.pulseRefreshQueued = false
        cardsProcess.running = true
        sinksProcess.running = true
        sourcesProcess.running = true
    }

    function finishPulseRefresh(): void {
        if (root.pulseProcessesRunning()) return
        if (root.pulseRefreshQueued) root.refreshPulse()
    }

    function schedulePulseRefresh(delay: int): void {
        if (root.shuttingDown) return
        pulseRefreshTimer.interval = delay
        pulseRefreshTimer.restart()
    }

    Component.onCompleted: {
        Qt.callLater(root.refreshPulse)
        root.schedulePulseRefresh(80)
    }
    Component.onDestruction: root.shuttingDown = true

    PwObjectTracker {
        objects: root.allNodes
    }

    Connections {
        target: Pipewire

        function onDefaultAudioSinkChanged(): void {
            root.settleDefault(Pipewire.defaultAudioSink, true)
            root.schedulePulseRefresh(80)
        }
        function onDefaultAudioSourceChanged(): void {
            root.settleDefault(Pipewire.defaultAudioSource, false)
            root.schedulePulseRefresh(80)
        }
    }

    Connections {
        target: root.defaultSink

        function onPropertiesChanged(): void { root.schedulePulseRefresh(120) }
    }

    Connections {
        target: root.defaultSource

        function onPropertiesChanged(): void { root.schedulePulseRefresh(120) }
    }

    Timer {
        id: verifyDefaultsTimer
        interval: 1500
        repeat: false
        onTriggered: root.verifyDefaults()
    }

    Timer {
        id: pulseRefreshTimer
        interval: 90
        repeat: false
        onTriggered: root.refreshPulse()
    }

    Timer {
        id: subscribeRetryTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (!root.shuttingDown) subscribeProcess.running = true
        }
    }

    Process {
        id: cardsProcess
        running: false
        command: ["pactl", "--format=json", "list", "cards"]
        stdout: StdioCollector {
            onStreamFinished: root.parseCards(text)
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) root.pulseError = "Не удалось прочитать конфигурацию звуковых карт"
            else root.pulseError = ""
            Qt.callLater(root.finishPulseRefresh)
        }
    }

    Process {
        id: sinksProcess
        running: false
        command: ["pactl", "--format=json", "list", "sinks"]
        stdout: StdioCollector {
            onStreamFinished: root.parseSinks(text)
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            Qt.callLater(root.finishPulseRefresh)
        }
    }

    Process {
        id: sourcesProcess
        running: false
        command: ["pactl", "--format=json", "list", "sources"]
        stdout: StdioCollector {
            onStreamFinished: root.parseSources(text)
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            Qt.callLater(root.finishPulseRefresh)
        }
    }

    Process {
        id: commandProcess
        running: false
        property string errorText: ""
        stderr: StdioCollector {
            onStreamFinished: commandProcess.errorText = String(text || "").trim()
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.errorText = commandProcess.errorText.length > 0
                    ? commandProcess.errorText.split("\n")[0]
                    : "Не удалось выполнить действие со звуком"
                if (commandProcess.errorText.length > 0)
                    console.warn("Forma audio command:", commandProcess.errorText)
            } else {
                root.errorText = ""
            }
            root.pumpCommands()
            root.schedulePulseRefresh(80)
        }
    }

    Process {
        id: subscribeProcess
        running: true
        command: ["pactl", "subscribe"]
        stderr: StdioCollector {}
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("on card") || line.includes("on sink")
                    || line.includes("on source") || line.includes("on server")) {
                    root.schedulePulseRefresh(90)
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (!root.shuttingDown) subscribeRetryTimer.restart()
        }
    }
}
