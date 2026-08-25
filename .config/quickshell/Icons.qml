pragma Singleton
import QtQuick

QtObject {
    readonly property string linuxLogo: "\u{F17C}"

    readonly property string cpu: "\u{F0EE0}"
    readonly property string memory: "\u{F035B}"
    readonly property string disk: "\u{F02CA}"

    readonly property var wifiLevels: ["\u{F092F}", "\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"]
    readonly property string ethernet: "\u{F0317}"
    readonly property string networkDisconnected: "\u{F05AA}"

    function wifiLevel(quality) {
        return wifiLevels[Math.max(0, Math.min(4, Math.floor(quality / 20)))];
    }

    readonly property string volumeHigh: "\u{F057E}"
    readonly property string volumeMedium: "\u{F0580}"
    readonly property string volumeLow: "\u{F057F}"
    readonly property string volumeMute: "\u{F075F}"
    readonly property string bluetooth: "\u{F00AF}"
    readonly property string headphones: "\u{F02CB}"
    readonly property string headset: "\u{F02CF}"
    readonly property string phone: "\u{F03F2}"
    readonly property string car: "\u{F010B}"

    readonly property var batteryLevels: [
        "\u{F008D}",
        "\u{F007A}",
        "\u{F007B}",
        "\u{F007C}",
        "\u{F007D}",
        "\u{F007E}",
        "\u{F007F}",
        "\u{F0080}",
        "\u{F0081}",
        "\u{F0082}"
    ]
    readonly property string batteryFull: "\u{F0079}"
    readonly property string batteryCharging: "\u{F06A5}"

    function batteryLevel(capacity) {
        if (capacity >= 95)
            return batteryFull;
        return batteryLevels[Math.max(0, Math.min(9, Math.floor(capacity / 10)))];
    }

    readonly property string brightnessDim: "\u{F00DE}"
    readonly property string brightnessBright: "\u{F00E0}"

    readonly property string powerPerformance: "\u{F0241}"
    readonly property string powerBalanced: "\u{F04C5}"
    readonly property string powerSaver: "\u{F032A}"

    readonly property string weatherSunny: "\u{F0599}"
    readonly property string weatherPartlyCloudy: "\u{F0595}"
    readonly property string weatherCloudy: "\u{F0590}"
    readonly property string weatherFog: "\u{F0591}"
    readonly property string weatherRainy: "\u{F0597}"
    readonly property string weatherSnow: "\u{F0598}"
    readonly property string weatherThunder: "\u{F067E}"
    readonly property string weatherWindy: "\u{F059D}"

    readonly property string microphone: "\u{F036C}"
    readonly property string microphoneOff: "\u{F036D}"
    readonly property string speaker: "\u{F04C3}"
    readonly property string lock: "\u{F033E}"
    readonly property string refresh: "\u{F0450}"
    readonly property string close: "\u{F0156}"
    readonly property string check: "\u{F012C}"
    readonly property string tune: "\u{F062E}"
    readonly property string monitor: "\u{F0359}"
    readonly property string camera: "\u{F0100}"
    readonly property string qrcode: "\u{F0433}"
    readonly property string linkVariant: "\u{F033F}"

    function weatherIcon(condition) {
        const c = (condition ?? "").toLowerCase();
        if (c.includes("thunder"))
            return weatherThunder;
        if (c.includes("snow") || c.includes("sleet") || c.includes("ice"))
            return weatherSnow;
        if (c.includes("drizzle") || c.includes("rain") || c.includes("shower") || c.includes("pellet"))
            return weatherRainy;
        if (c.includes("fog") || c.includes("mist") || c.includes("haze"))
            return weatherFog;
        if (c.includes("partly") || c.includes("interval") || c.includes("broken"))
            return weatherPartlyCloudy;
        if (c.includes("cloud") || c.includes("overcast"))
            return weatherCloudy;
        if (c.includes("wind"))
            return weatherWindy;
        return weatherSunny;
    }
}
