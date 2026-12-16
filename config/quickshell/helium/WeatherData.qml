pragma Singleton
// Weather from Open-Meteo (free, no key), refreshed every 15 min. Location = the one
// Noctalia stores (~/.cache/noctalia/location.json), London if missing.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: w
    property string place: "London"
    property real lat: 25.077
    property real lon: 55.309
    property var current: null      // { temp, feels, humidity, wind, uv, code, day }
    property var hours: []          // next 12: { time: Date, temp, code, day, rain }
    property var days: []           // 7: { date: Date, min, max, code, rain }
    property string sunrise: ""
    property string sunset: ""

    // WMO weather code -> [Tabler icon (day), night icon, words]
    function info(code, day) {
        const c = Number(code)
        if (c === 0) return [day ? "sun" : "moon", "Clear"]
        if (c <= 2) return [day ? "cloud-sun" : "moon", c === 1 ? "Mostly clear" : "Partly cloudy"]
        if (c === 3) return ["cloud", "Overcast"]
        if (c === 45 || c === 48) return ["mist", "Fog"]
        if (c >= 51 && c <= 57) return ["cloud-rain", "Drizzle"]
        if (c >= 61 && c <= 67) return ["cloud-rain", "Rain"]
        if (c >= 71 && c <= 77) return ["snowflake", "Snow"]
        if (c >= 80 && c <= 82) return ["cloud-rain", "Showers"]
        if (c === 85 || c === 86) return ["snowflake", "Snow showers"]
        if (c >= 95) return ["cloud-storm", "Thunderstorm"]
        return ["cloud", "Cloudy"]
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/noctalia/location.json"
        printErrors: false
        onLoaded: {
            try {
                const l = JSON.parse(text())
                if (l.latitude !== undefined) { w.lat = l.latitude; w.lon = l.longitude }
                if (l.address) w.place = l.address
            } catch (e) {}
            fetch.running = true
        }
        onLoadFailed: fetch.running = true
    }

    Process {
        id: fetch
        command: ["curl", "-fsS", "--max-time", "10",
            "https://api.open-meteo.com/v1/forecast?latitude=" + w.lat + "&longitude=" + w.lon
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,uv_index,weather_code,is_day"
            + "&hourly=temperature_2m,weather_code,is_day,precipitation_probability"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
            + "&timezone=auto&forecast_days=7"]
        stdout: StdioCollector {
            onStreamFinished: {
                let r
                try { r = JSON.parse(text) } catch (e) { return }   // keep the last good data
                const c = r.current
                w.current = { temp: c.temperature_2m, feels: c.apparent_temperature, humidity: c.relative_humidity_2m,
                              wind: c.wind_speed_10m, uv: c.uv_index, code: c.weather_code, day: !!c.is_day }
                const now = c.time, h = r.hourly
                const start = Math.max(0, h.time.findIndex(t => t >= now))
                const hours = []
                for (let i = start; i < Math.min(start + 12, h.time.length); i++)
                    hours.push({ time: new Date(h.time[i]), temp: h.temperature_2m[i], code: h.weather_code[i], day: !!h.is_day[i], rain: h.precipitation_probability[i] })
                w.hours = hours
                const d = r.daily, days = []
                for (let i = 0; i < d.time.length; i++)
                    days.push({ date: new Date(d.time[i] + "T12:00"), min: d.temperature_2m_min[i], max: d.temperature_2m_max[i], code: d.weather_code[i], rain: d.precipitation_probability_max[i] })
                w.days = days
                w.sunrise = d.sunrise[0] ? d.sunrise[0].slice(11) : ""
                w.sunset = d.sunset[0] ? d.sunset[0].slice(11) : ""
            }
        }
    }
    Timer { interval: 15 * 60000; repeat: true; running: true; onTriggered: fetch.running = true }
    function refresh() { fetch.running = true }
}
