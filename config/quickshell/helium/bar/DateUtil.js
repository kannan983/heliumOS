.pragma library
// ISO-8601 week: the week owning the Thursday of this date's Monday-based week.
function isoWeek(d) {
    const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
    const day = t.getUTCDay() || 7
    t.setUTCDate(t.getUTCDate() + 4 - day)
    const start = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
    return Math.ceil(((t - start) / 86400000 + 1) / 7)
}
function dayOfYear(d) {
    return Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(d.getFullYear(), 0, 1)) / 86400000) + 1
}
function daysInYear(y) { return new Date(y, 1, 29).getMonth() === 1 ? 366 : 365 }
