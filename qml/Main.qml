pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtQuick.Effects
import QtMultimedia

ApplicationWindow {
    id: rootWindow
    visible: true
    width: 412
    height: 915
    title: "Rorno"
    color: bgCol

    // ---- Motion tokens ----
    readonly property int animFast: 120
    readonly property int animNormal: 200
    readonly property int animSlow: 300
    readonly property int easingOut: Easing.OutCubic
    readonly property int easingInOut: Easing.InOutQuad

    function resolveCtx(name) {
        switch (name) {
        case "platformHelper":
            return (typeof platformHelper !== "undefined") ? platformHelper : null
        case "themeManager":
            return (typeof themeManager !== "undefined") ? themeManager : null
        case "settingsManager":
            return (typeof settingsManager !== "undefined") ? settingsManager : null
        case "appController":
            return (typeof appController !== "undefined") ? appController : null
        case "favoritesManager":
            return (typeof favoritesManager !== "undefined") ? favoritesManager : null
        case "mediaCache":
            return (typeof mediaCache !== "undefined") ? mediaCache : null
        case "searchController":
            return (typeof searchController !== "undefined") ? searchController : null
        case "rule34Client":
            return (typeof rule34Client !== "undefined") ? rule34Client : null
        case "animationController":
            return (typeof animationController !== "undefined") ? animationController : null
        case "hotkeysManager":
            return (typeof hotkeysManager !== "undefined") ? hotkeysManager : null
        case "textWindow":
            return (typeof textWindow !== "undefined") ? textWindow : null
        default:
            return null
        }
    }

    function readProp(ctxName, propName, fallback) {
        try {
            const obj = resolveCtx(ctxName)
            if (!obj) return fallback
            const val = obj[propName]
            return (val !== undefined && val !== null) ? val : fallback
        } catch (e) {
            return fallback
        }
    }

    function callMethod(ctxName, methodName, args) {
        try {
            const obj = resolveCtx(ctxName)
            if (!obj || typeof obj[methodName] !== "function") return undefined
            return obj[methodName].apply(obj, args || [])
        } catch (e) {
            return undefined
        }
    }

    readonly property bool isAndroid: Boolean(readProp("platformHelper", "isAndroid", Qt.platform.os === "android"))
    readonly property color bgCol: readProp("themeManager", "bgColor", "#0F1115")
    readonly property color surfaceCol: readProp("themeManager", "surfaceColor", "#161B26")
    readonly property color textCol: readProp("themeManager", "textColor", "#F8FAFC")
    readonly property color mutedCol: readProp("themeManager", "mutedText", "#94A3B8")
    readonly property color accentCol: readProp("themeManager", "accentColor", "#2563EB")
    readonly property string currentTheme: String(readProp("themeManager", "themeName", "Midnight"))
    readonly property string fontFam: isAndroid
        ? (Qt.application.font.family || "sans-serif")
        : String(readProp("themeManager", "fontFamily", "Segoe UI"))
    readonly property int basePt: {
        const ptVal = Number(readProp("settingsManager", "fontSizePt",
                                      readProp("themeManager", "fontSizePt", 13)))
        return isFinite(ptVal) && ptVal > 0 ? Math.max(10, Math.min(24, Math.round(ptVal))) : 13
    }

    readonly property string currentDownloadDir: {
        const fallbackDl = String(readProp("platformHelper", "downloadsDir",
                                           readProp("appController", "downloadsPath", "")))
        return String(readProp("settingsManager", "downloadDir", fallbackDl))
    }

    readonly property string currentFavoritesMediaDir: {
        const fallbackFav = String(readProp("platformHelper", "favoritesMediaDir", ""))
        return String(readProp("settingsManager", "favoritesMediaDir", fallbackFav))
    }

    readonly property bool blurPreviewsEnabled: Boolean(readProp("settingsManager", "blurFeedPreviews", false))
    property real previewBlurStrength: {
        const raw = Number(readProp("settingsManager", "blurStrength", 1.0))
        if (!isFinite(raw)) return 1.0
        const norm = raw > 1.0 ? (raw / 100.0) : raw
        return Math.max(0.10, Math.min(1.00, norm))
    }
    readonly property bool autoLockEnabled: Boolean(readProp("settingsManager", "autoLockOnMinimize", false))
    readonly property bool clearHistoryOnMinimizeEnabled: Boolean(readProp("settingsManager", "clearHistoryOnMinimize", false))
    readonly property int seekStepSec: {
        const v = Number(readProp("settingsManager", "seekStepSeconds", 5))
        return (v === 5 || v === 10 || v === 15) ? v : 5
    }

    readonly property int touchMin: 48
    readonly property bool isLandscape: width > height
    readonly property color strokeCol: Qt.rgba(textCol.r, textCol.g, textCol.b, 0.12)
    readonly property color pillBgCol: Qt.rgba(textCol.r, textCol.g, textCol.b, 0.08)

    property int currentTab: 0
    property bool welcomeDismissed: true
    property bool authUnlocked: false
    property bool guestMode: false
    property string appPinCode: {
        const savedPin = String(readProp("settingsManager", "appPinCode", "")).trim()
        if (/^\d{4}$/.test(savedPin)) {
            return savedPin
        }
        const sm = resolveCtx("settingsManager")
        if (sm && sm.appPinCode !== undefined) {
            try { sm.appPinCode = "5253" } catch (e) {}
        }
        return "5253"
    }
    property string guestPinCode: {
        const savedGuest = String(readProp("settingsManager", "guestPinCode", "")).trim()
        return /^\d{4}$/.test(savedGuest) ? savedGuest : ""
    }
    property string pinSettingsStatus: ""
    property bool staggeredMode: Boolean(readProp("settingsManager", "staggeredMode", false))
    property bool searchHelpOpen: false

    property var allPosts: []
    property var filteredPosts: []
    property var favoritesList: []
    property var favoritePostsList: []
    property var filteredFavoritesList: []
    property var historyList: []
    property var tagChips: []
    property var blacklistChips: []
    property var lastRemovedFav: null

    property int favMediaFilter: 0 // 0: Все, 1: Фото, 2: Видео
    property string favTagFilter: ""

    property int currentIndex: 0
    property int currentPage: 0
    property string activeTags: ""
    property string statusText: "Готово к работе"
    property string errorMessage: ""
    property string errorHint: ""

    property bool viewerOpen: false
    property bool viewerFromFavorites: false
    property var viewerPosts: []
    property int viewerIndex: 0
    property var viewerPost: ({})
    property bool hudVisible: true
    property bool viewerScreenLocked: false
    property bool exitArmed: false
    property string folderTargetKey: "downloadDir"
    property int currentVolumePercent: {
        const vol = Number(readProp("settingsManager", "lastVolumePercent",
                                    readProp("appController", "volumePercent", 80)))
        return isFinite(vol) ? Math.max(0, Math.min(100, Math.round(vol))) : 80
    }

    readonly property bool viewerIsVideo: Boolean(rootWindow.viewerPost && rootWindow.viewerPost.isVideo)

    readonly property var currentPost: (filteredPosts.length > 0
                                        && currentIndex >= 0
                                        && currentIndex < filteredPosts.length)
                                       ? filteredPosts[currentIndex]
                                       : null

    readonly property var vp: (videoLoader.status === Loader.Ready
                              && videoLoader.item
                              && videoLoader.item.player)
                              ? videoLoader.item.player
                              : null

    readonly property var vAudioOut: (videoLoader.status === Loader.Ready
                                    && videoLoader.item
                                    && videoLoader.item.audioOut)
                                   ? videoLoader.item.audioOut
                                   : null

    readonly property bool fastForwardActive: (videoLoader.status === Loader.Ready
                                              && videoLoader.item
                                              && Boolean(videoLoader.item.fastForwardHeld))
                                             ? true
                                             : false

    function pt(m) {
        return Math.max(11, Math.round(rootWindow.basePt * m))
    }

    function uiPx(scale, minPx) {
        const floorPx = (typeof minPx === "number" && minPx > 0) ? minPx : 12
        const pxFromPt = rootWindow.basePt * (rootWindow.isAndroid ? 1.25 : 1.33) * scale
        return Math.max(floorPx, Math.round(pxFromPt))
    }

    function buildNetworkHint(errorText) {
        const msg = String(errorText || "").toLowerCase()
        if (msg.indexOf("not found") >= 0 || msg.indexOf("host ") >= 0 || msg.indexOf("dns") >= 0) {
            return "Не удалось определить адрес хоста (DNS/сеть). Проверьте интернет, VPN или частный DNS (например, 1.1.1.1 / 8.8.8.8) либо адрес API в клиенте."
        }
        return "Проверьте подключение к сети и повторите запрос."
    }

    function clearSearchHistoryNow() {
        rootWindow.callMethod("settingsManager", "clearSearchHistory", [])
        rootWindow.callMethod("appController", "clearSearchHistory", [])
        rootWindow.historyList = []
    }

    function setScreenLocked(locked) {
        rootWindow.hapticTap(15)
        rootWindow.viewerScreenLocked = Boolean(locked)
        if (rootWindow.viewerScreenLocked) {
            rootWindow.hudVisible = false
            if (videoLoader.status === Loader.Ready && videoLoader.item && videoLoader.item.releaseFastForward) {
                videoLoader.item.releaseFastForward()
            }
        } else {
            rootWindow.hudVisible = true
            const timeoutMs = Number(readProp("settingsManager", "idleHideTimeoutMs", 4500)) || 4500
            callMethod("animationController", "startHudTimer", [timeoutMs])
        }
    }

    function lockAppNow() {
        rootWindow.hapticTap(20)
        rootWindow.closeViewer()
        rootWindow.authUnlocked = false
    }

    function persistFavoritesNow() {
        if (rootWindow.guestMode) return

        const fm = resolveCtx("favoritesManager")
        if (fm) {
            if (typeof fm.saveNow === "function") {
                try { fm.saveNow() } catch (e) {}
            } else if (typeof fm.save === "function") {
                try { fm.save() } catch (e) {}
            }
        }

        const sm = resolveCtx("settingsManager")
        if (sm) {
            try {
                if (sm.savedFavoritesJson !== undefined && rootWindow.favoritesList !== undefined) {
                    sm.savedFavoritesJson = JSON.stringify(rootWindow.favoritesList)
                }
            } catch (e) {
                console.warn("Failed to serialize favoritesList:", e)
            }

            try {
                if (sm.savedFavoritePostsJson !== undefined && rootWindow.favoritePostsList !== undefined) {
                    sm.savedFavoritePostsJson = JSON.stringify(rootWindow.favoritePostsList)
                }
            } catch (e) {
                console.warn("Failed to serialize favoritePostsList:", e)
            }

            if (typeof sm.sync === "function") {
                try { sm.sync() } catch (e) {}
            }
        }
    }

    function changeAppPin(currentPinInput, nextPinInput, confirmPinInput, guestPinInput) {
        const curPin = String(currentPinInput || "").trim()
        const nextPin = String(nextPinInput || "").trim()
        const confPin = String(confirmPinInput || "").trim()
        const gPin = String(guestPinInput || "").trim()

        const hasPinChange = (nextPin.length > 0 || confPin.length > 0 || curPin.length > 0)
        const hasGuestChange = (gPin !== rootWindow.guestPinCode)

        if (!hasPinChange && !hasGuestChange) {
            rootWindow.pinSettingsStatus = "Введите новый PIN-код или гостевой PIN-код"
            return false
        }

        if (hasPinChange) {
            if (!/^\d{4}$/.test(curPin)) {
                rootWindow.pinSettingsStatus = "Введите текущий 4-значный PIN-код"
                return false
            }
            if (curPin !== rootWindow.appPinCode) {
                rootWindow.pinSettingsStatus = "Текущий PIN-код указан неверно"
                return false
            }
            if (!/^\d{4}$/.test(nextPin)) {
                rootWindow.pinSettingsStatus = "Новый PIN-код должен состоять из 4 цифр"
                return false
            }
            if (nextPin !== confPin) {
                rootWindow.pinSettingsStatus = "Новый PIN-код и подтверждение не совпадают"
                return false
            }
        }

        if (gPin.length > 0 && !/^\d{4}$/.test(gPin)) {
            rootWindow.pinSettingsStatus = "Гостевой PIN-код должен состоять из 4 цифр (или быть пустым)"
            return false
        }

        if (hasPinChange && nextPin.length > 0 && gPin.length > 0 && nextPin === gPin) {
            rootWindow.pinSettingsStatus = "Гостевой PIN-код не должен совпадать с основным"
            return false
        }

        const sm = resolveCtx("settingsManager")
        try {
            if (hasPinChange && sm && sm.appPinCode !== undefined) {
                sm.appPinCode = nextPin
            }
            if (sm && sm.guestPinCode !== undefined) {
                sm.guestPinCode = gPin
            }
            if (sm && typeof sm.sync === "function") {
                sm.sync()
            }
        } catch (e) {
            console.warn("Failed to save PIN settings:", e)
            rootWindow.pinSettingsStatus = "Ошибка при сохранении PIN-кода"
            return false
        }

        if (hasPinChange) {
            rootWindow.appPinCode = nextPin
        }
        rootWindow.guestPinCode = gPin
        rootWindow.pinSettingsStatus = ""
        rootWindow.showToast(hasPinChange && hasGuestChange
                               ? "PIN-код и гостевой PIN обновлены"
                               : (hasPinChange ? "PIN-код обновлён" : "Гостевой PIN-код сохранён"))
        return true
    }

    function formatTime(ms) {
        if (typeof ms !== "number" || !isFinite(ms) || ms < 0) return "0:00"
        const totalSec = Math.floor(ms / 1000)
        const m = Math.floor(totalSec / 60)
        const s = totalSec % 60
        return m + ":" + (s < 10 ? "0" + s : s)
    }

    function toFileUrl(pathStr) {
        const clean = String(pathStr || "").trim()
        if (clean.length === 0) return ""
        if (clean.indexOf("file://") === 0) return clean
        if (clean.indexOf("content://") === 0) return clean
        return "file:///" + clean.replace(/^\/+/, "")
    }

    function fromFileUrl(urlVal) {
        const s = String(urlVal || "").trim()
        if (s.indexOf("file:///") === 0) {
            return decodeURIComponent(s.slice(7))
        }
        if (s.indexOf("file://") === 0) {
            return decodeURIComponent(s.slice(7))
        }
        return s
    }

    function isPrivateAppPath(pathStr) {
        const p = String(pathStr || "").toLowerCase()
        if (p.length === 0) return false
        return p.indexOf("/data/data/") >= 0
                || p.indexOf("/data/user/") >= 0
                || p.indexOf("/android/data/") >= 0
    }

    function showToast(msg) {
        rootWindow.statusText = String(msg || "")
        toastSnackbar.message = String(msg || "")
        toastSnackbar.open()
    }

    function openFolderPicker(targetKey, currentPath) {
        rootWindow.folderTargetKey = targetKey
        pathFolderDialog.currentFolder = rootWindow.toFileUrl(currentPath)
        pathFolderDialog.open()
    }

    function openPathExternally(pathStr) {
        const cleanPath = String(pathStr || "").trim()
        if (cleanPath.length === 0) {
            infoPopup.dialogTitle = "Путь не задан"
            infoPopup.dialogBody = "Не удалось определить путь к папке."
            infoPopup.open()
            return
        }
        if (rootWindow.isAndroid && rootWindow.isPrivateAppPath(cleanPath)) {
            infoPopup.dialogTitle = "Приватное хранилище"
            infoPopup.dialogBody = "Папка внутри приватного хранилища приложения, доступна только из Rorno."
            infoPopup.open()
            return
        }
        const ok = Qt.openUrlExternally(rootWindow.toFileUrl(cleanPath))
        if (!ok && rootWindow.isAndroid) {
            infoPopup.dialogTitle = "Приватное хранилище"
            infoPopup.dialogBody = "Папка внутри приватного хранилища приложения, доступна только из Rorno."
            infoPopup.open()
        }
    }

    function resetPathToDefault(targetKey) {
        const sm = resolveCtx("settingsManager")
        if (targetKey === "downloadDir") {
            const defDl = String(readProp("platformHelper", "downloadsDir",
                                          readProp("appController", "downloadsPath", "")))
            if (sm && sm.downloadDir !== undefined) sm.downloadDir = defDl
            rootWindow.showToast("Путь обновлён")
        } else if (targetKey === "favoritesMediaDir") {
            const defFav = String(readProp("platformHelper", "favoritesMediaDir", ""))
            if (sm && sm.favoritesMediaDir !== undefined) sm.favoritesMediaDir = defFav
            rootWindow.showToast("Путь обновлён")
        }
    }

    function mediaSourceForUrl(url) {
        const u = String(url || "")
        if (u.length === 0) return ""
        if (u.indexOf("file://") === 0 || u.indexOf("/") === 0) {
            return toFileUrl(u)
        }
        const hasIt = Boolean(callMethod("mediaCache", "contains", [u]))
        if (hasIt) {
            const p = callMethod("mediaCache", "pathForUrl", [u])
            if (p && String(p).length > 0) {
                return toFileUrl(String(p))
            }
        }
        return u
    }

    function hapticTap(ms) {
        if (!rootWindow.isAndroid) return
        const dur = (typeof ms === "number" && ms > 0) ? ms : 15
        callMethod("platformHelper", "vibrate", [dur])
    }

    function splitTokens(raw) {
        if (!raw) return []
        const str = Array.isArray(raw) ? raw.join(" ") : String(raw)
        return str.split(/[\s,]+/).map(function(t) { return t.trim() }).filter(function(t) { return t.length > 0 })
    }

    function syncChipsFromState() {
        rootWindow.tagChips = splitTokens(rootWindow.activeTags)
        const blRaw = readProp("searchController", "blacklistRaw",
                               readProp("settingsManager", "blacklistRaw", ""))
        rootWindow.blacklistChips = splitTokens(blRaw)
    }

    function applyTagChipsToQuery() {
        rootWindow.activeTags = rootWindow.tagChips.join(" ")
    }

    function addTagChip(rawText) {
        const tokens = splitTokens(rawText)
        if (tokens.length === 0) return
        const next = rootWindow.tagChips.slice()
        for (let i = 0; i < tokens.length; ++i) {
            if (next.indexOf(tokens[i]) < 0) next.push(tokens[i])
        }
        rootWindow.tagChips = next
        applyTagChipsToQuery()
    }

    function removeTagChip(tag) {
        rootWindow.tagChips = rootWindow.tagChips.filter(function(t) { return t !== tag })
        applyTagChipsToQuery()
    }

    function addBlacklistChip(rawText) {
        const tokens = splitTokens(rawText)
        if (tokens.length === 0) return
        const next = rootWindow.blacklistChips.slice()
        for (let i = 0; i < tokens.length; ++i) {
            if (next.indexOf(tokens[i]) < 0) next.push(tokens[i])
        }
        rootWindow.blacklistChips = next
        commitBlacklistChips()
    }

    function removeBlacklistChip(tag) {
        rootWindow.blacklistChips = rootWindow.blacklistChips.filter(function(t) { return t !== tag })
        commitBlacklistChips()
    }

    function commitBlacklistChips() {
        const joined = rootWindow.blacklistChips.join(", ")
        const sm = resolveCtx("settingsManager")
        if (sm && sm.blacklistRaw !== undefined) sm.blacklistRaw = joined
        callMethod("searchController", "setBlacklistFromRaw", [joined])
        applyFilterAndRefresh()
    }

    function resetAllFilters() {
        rootWindow.tagChips = []
        rootWindow.activeTags = ""
        rootWindow.blacklistChips = []
        rootWindow.errorMessage = ""
        rootWindow.errorHint = ""
        commitBlacklistChips()
        triggerSearch("", 0)
    }

    function postMatchesFavFilters(metaObj) {
        const isVid = Boolean(metaObj && metaObj.isVideo)
        if (rootWindow.favMediaFilter === 1 && isVid) return false
        if (rootWindow.favMediaFilter === 2 && !isVid) return false

        const q = String(rootWindow.favTagFilter || "").trim().toLowerCase()
        if (q.length > 0) {
            const tokens = q.split(/\s+/).filter(function(t) { return t.length > 0 })
            const hay = (String((metaObj && metaObj.tags) || "") + " #" + String((metaObj && metaObj.id) || "")).toLowerCase()
            for (let i = 0; i < tokens.length; ++i) {
                if (hay.indexOf(tokens[i]) < 0) return false
            }
        }
        return true
    }

    function rebuildFilteredFavorites() {
        if (rootWindow.guestMode) {
            rootWindow.filteredFavoritesList = []
            return
        }
        const out = []
        for (let i = 0; i < rootWindow.favoritesList.length; ++i) {
            const idStr = String(rootWindow.favoritesList[i] || "")
            if (idStr.length === 0) continue
            const meta = rootWindow.findFavMeta(idStr)
            if (postMatchesFavFilters(meta)) {
                out.push(idStr)
            }
        }
        rootWindow.filteredFavoritesList = out
    }

    function syncBackendLists() {
        if (rootWindow.guestMode) {
            rootWindow.favoritesList = []
            rootWindow.favoritePostsList = []
            rootWindow.filteredFavoritesList = []
            rootWindow.historyList = []
            return
        }

        const fm = resolveCtx("favoritesManager")
        if (fm) {
            const fav = readProp("favoritesManager", "favorites", null)
            if (fav !== null && fav !== undefined) {
                rootWindow.favoritesList = normalizePosts(fav).map(function(x) { return String(x) })
            }

            const favPosts = readProp("favoritesManager", "favoritePosts", null)
            if (favPosts !== null && favPosts !== undefined) {
                rootWindow.favoritePostsList = normalizePosts(favPosts)
            }
        }

        if (rootWindow.favoritesList.length === 0) {
            const rawFavJson = String(readProp("settingsManager", "savedFavoritesJson", ""))
            if (rawFavJson.length > 0) {
                try {
                    const parsed = JSON.parse(rawFavJson)
                    if (Array.isArray(parsed) && parsed.length > 0) {
                        rootWindow.favoritesList = parsed.map(function(x) { return String(x) })
                    }
                } catch (e) {}
            }
        }

        if (rootWindow.favoritePostsList.length === 0) {
            const rawPostsJson = String(readProp("settingsManager", "savedFavoritePostsJson", ""))
            if (rawPostsJson.length > 0) {
                try {
                    const parsedPosts = JSON.parse(rawPostsJson)
                    if (Array.isArray(parsedPosts) && parsedPosts.length > 0) {
                        rootWindow.favoritePostsList = parsedPosts
                    }
                } catch (e) {}
            }
        }

        const hist = readProp("appController", "searchHistory",
                              readProp("settingsManager", "searchHistory", null))
        if (Array.isArray(hist)) rootWindow.historyList = hist.slice()

        const missing = callMethod("favoritesManager", "idsMissingMeta", [])
        if (Array.isArray(missing)) {
            for (let i = 0; i < missing.length; ++i) {
                callMethod("rule34Client", "fetchPostMeta", [missing[i]])
            }
        }

        rebuildFilteredFavorites()
    }

    function isFavoriteId(postId) {
        if (rootWindow.guestMode) return false
        if (postId === undefined || postId === null) return false
        return rootWindow.favoritesList.indexOf(String(postId)) >= 0
    }

    function findFavMeta(idStr) {
        if (rootWindow.guestMode) {
            return ({ id: idStr, previewUrl: "", fileUrl: "", tags: "", isVideo: false })
        }
        for (let i = 0; i < rootWindow.favoritePostsList.length; ++i) {
            const p = rootWindow.favoritePostsList[i]
            if (p && String(p.id) === idStr) return p
        }
        for (let j = 0; j < rootWindow.allPosts.length; ++j) {
            const ap = rootWindow.allPosts[j]
            if (ap && String(ap.id) === idStr) return ap
        }
        return ({ id: idStr, previewUrl: "", fileUrl: "", tags: "", isVideo: false })
    }

    function buildFavoritesViewerList(idsSource) {
        if (rootWindow.guestMode) return []
        const src = Array.isArray(idsSource) ? idsSource : rootWindow.favoritesList
        const list = []
        for (let i = 0; i < src.length; ++i) {
            const idStr = String(src[i] || "")
            if (idStr.length === 0) continue
            list.push(findFavMeta(idStr))
        }
        return list
    }

    function togglePostFavorite(postObjOrId) {
        if (rootWindow.guestMode) return
        hapticTap(15)
        const idStr = (typeof postObjOrId === "object" && postObjOrId !== null)
                ? String(postObjOrId.id || "")
                : String(postObjOrId || "")
        if (idStr.length === 0) return

        const postObj = (typeof postObjOrId === "object" && postObjOrId !== null)
                ? postObjOrId : findFavMeta(idStr)

        const next = rootWindow.favoritesList.slice()
        const idx = next.indexOf(idStr)
        const willAdd = idx < 0

        if (willAdd) {
            next.unshift(idStr)
            const nextMeta = rootWindow.favoritePostsList.filter(function(item) {
                return !item || String(item.id) !== idStr
            })
            nextMeta.unshift(postObj)
            rootWindow.favoritePostsList = nextMeta
        } else {
            next.splice(idx, 1)
            rootWindow.favoritePostsList = rootWindow.favoritePostsList.filter(function(item) {
                return !item || String(item.id) !== idStr
            })
        }
        rootWindow.favoritesList = next
        rebuildFilteredFavorites()

        const fm = resolveCtx("favoritesManager")
        if (fm) {
            if (typeof fm.setFavorite === "function") {
                callMethod("favoritesManager", "setFavorite", [idStr, willAdd])
                if (willAdd && typeof fm.setPostMeta === "function") {
                    callMethod("favoritesManager", "setPostMeta", [idStr, postObj])
                }
            } else {
                callMethod("favoritesManager", "toggleFavoritePost", [postObj])
            }
        }

        if (willAdd) {
            favBadgeBounce.restart()
        }
        persistFavoritesNow()

        if (rootWindow.viewerOpen && rootWindow.viewerFromFavorites) {
            const updatedFavPosts = buildFavoritesViewerList(rootWindow.filteredFavoritesList)
            if (updatedFavPosts.length === 0) {
                rootWindow.closeViewer()
            } else {
                rootWindow.viewerPosts = updatedFavPosts
                rootWindow.viewerIndex = Math.min(rootWindow.viewerIndex, updatedFavPosts.length - 1)
                rootWindow.viewerPost = updatedFavPosts[rootWindow.viewerIndex]
            }
        }
    }

    function removeFavoriteWithUndo(idStr) {
        if (rootWindow.guestMode) return
        const cleanId = String(idStr || "")
        if (cleanId.length === 0) return
        const meta = findFavMeta(cleanId)
        rootWindow.lastRemovedFav = { id: cleanId, meta: meta }

        rootWindow.favoritesList = rootWindow.favoritesList.filter(function(x) { return String(x) !== cleanId })
        rootWindow.favoritePostsList = rootWindow.favoritePostsList.filter(function(p) {
            return !p || String(p.id) !== cleanId
        })
        rebuildFilteredFavorites()

        const fm = resolveCtx("favoritesManager")
        if (fm) {
            callMethod("favoritesManager", "setFavorite", [cleanId, false])
        }
        persistFavoritesNow()
        undoSnackbar.open()
    }

    function undoRemoveFavorite() {
        if (rootWindow.guestMode || !rootWindow.lastRemovedFav) return
        const item = rootWindow.lastRemovedFav
        rootWindow.lastRemovedFav = null

        if (rootWindow.favoritesList.indexOf(item.id) < 0) {
            rootWindow.favoritesList = [item.id].concat(rootWindow.favoritesList)
        }
        if (item.meta) {
            const filteredMeta = rootWindow.favoritePostsList.filter(function(p) {
                return !p || String(p.id) !== item.id
            })
            filteredMeta.unshift(item.meta)
            rootWindow.favoritePostsList = filteredMeta
        }
        rebuildFilteredFavorites()

        const fm = resolveCtx("favoritesManager")
        if (fm) {
            callMethod("favoritesManager", "setFavorite", [item.id, true])
            if (item.meta && typeof fm.setPostMeta === "function") {
                callMethod("favoritesManager", "setPostMeta", [item.id, item.meta])
            }
        }
        persistFavoritesNow()
        favBadgeBounce.restart()
        undoSnackbar.close()
    }

    function normalizePosts(raw) {
        if (!raw) return []
        if (Array.isArray(raw)) return raw
        if (typeof raw.length === "number") {
            const res = []
            for (let i = 0; i < raw.length; ++i) res.push(raw[i])
            return res
        }
        return []
    }

    function applyFilterAndRefresh() {
        const filtered = callMethod("searchController", "filterVariantPosts", [rootWindow.allPosts])
        rootWindow.filteredPosts = Array.isArray(filtered) ? filtered : rootWindow.allPosts
        if (rootWindow.currentIndex >= rootWindow.filteredPosts.length) {
            rootWindow.currentIndex = Math.max(0, rootWindow.filteredPosts.length - 1)
        }
        updateStatusSummary()
    }

    function updateStatusSummary() {
        const total = rootWindow.filteredPosts.length
        const isBusy = Boolean(readProp("rule34Client", "busy", false))
        if (total === 0) {
            rootWindow.statusText = isBusy ? "Загрузка..." : "Нет постов"
        } else {
            rootWindow.statusText = (rootWindow.currentIndex + 1) + "/" + total
                    + " • Стр. " + (rootWindow.currentPage + 1)
        }
    }

    function triggerSearch(queryStr, pageNum) {
        const cleanQuery = String(queryStr || "").trim()
        rootWindow.activeTags = cleanQuery
        rootWindow.tagChips = splitTokens(cleanQuery)
        rootWindow.currentPage = Math.max(0, pageNum)
        rootWindow.errorMessage = ""
        rootWindow.errorHint = ""

        if (cleanQuery.length > 0 && !rootWindow.guestMode) {
            callMethod("appController", "addSearchHistory", [cleanQuery])
            const hist = readProp("appController", "searchHistory", null)
            if (Array.isArray(hist)) {
                rootWindow.historyList = hist.slice()
            } else {
                const nextH = rootWindow.historyList.filter(function(h) { return h !== cleanQuery })
                nextH.unshift(cleanQuery)
                rootWindow.historyList = nextH.slice(0, 25)
            }
        }

        const lim = Number(readProp("settingsManager", "pageLimit", 40)) || 40
        callMethod("rule34Client", "fetchPosts", [cleanQuery, rootWindow.currentPage, lim])
        callMethod("animationController", "startSkeleton", ["Загрузка постов"])
        updateStatusSummary()
    }

    function openViewerFromFeed(index) {
        if (rootWindow.filteredPosts.length === 0) return
        const idx = Math.max(0, Math.min(rootWindow.filteredPosts.length - 1, index))
        rootWindow.currentIndex = idx
        updateStatusSummary()
        rootWindow.viewerScreenLocked = false
        rootWindow.viewerFromFavorites = false
        rootWindow.viewerPosts = rootWindow.filteredPosts.slice()
        rootWindow.viewerIndex = idx
        rootWindow.viewerPost = rootWindow.viewerPosts[idx]
        photoStage.resetPhotoTransform()
        rootWindow.viewerOpen = true
        rootWindow.hudVisible = true
        const timeoutMs = Number(readProp("settingsManager", "idleHideTimeoutMs", 4500)) || 4500
        callMethod("animationController", "startHudTimer", [timeoutMs])
    }

    function openViewerFromFilteredFavorites(index) {
        if (rootWindow.guestMode) return
        const favList = buildFavoritesViewerList(rootWindow.filteredFavoritesList)
        if (favList.length === 0) return
        const idx = Math.max(0, Math.min(favList.length - 1, index))
        rootWindow.viewerScreenLocked = false
        rootWindow.viewerFromFavorites = true
        rootWindow.viewerPosts = favList
        rootWindow.viewerIndex = idx
        rootWindow.viewerPost = favList[idx]
        photoStage.resetPhotoTransform()
        rootWindow.viewerOpen = true
        rootWindow.hudVisible = true
        const timeoutMs = Number(readProp("settingsManager", "idleHideTimeoutMs", 4500)) || 4500
        callMethod("animationController", "startHudTimer", [timeoutMs])
    }

    function stepViewerPost(delta) {
        if (rootWindow.viewerScreenLocked) return
        if (!rootWindow.viewerOpen || rootWindow.viewerPosts.length === 0) return
        const nextIdx = rootWindow.viewerIndex + delta
        if (nextIdx >= 0 && nextIdx < rootWindow.viewerPosts.length) {
            viewerSlideAnim.direction = delta >= 0 ? 1 : -1
            photoStage.resetPhotoTransform()
            rootWindow.viewerIndex = nextIdx
            rootWindow.viewerPost = rootWindow.viewerPosts[nextIdx]
            viewerSlideAnim.restart()
            if (!rootWindow.viewerFromFavorites) {
                rootWindow.currentIndex = nextIdx
                updateStatusSummary()
            }
        } else if (!rootWindow.viewerFromFavorites) {
            if (delta > 0 && !Boolean(readProp("rule34Client", "busy", false))) {
                triggerSearch(rootWindow.activeTags, rootWindow.currentPage + 1)
            } else if (delta < 0 && rootWindow.currentPage > 0 && !Boolean(readProp("rule34Client", "busy", false))) {
                triggerSearch(rootWindow.activeTags, rootWindow.currentPage - 1)
            }
        }
    }

    function closeViewer() {
        if (videoLoader.status === Loader.Ready && videoLoader.item && videoLoader.item.releaseFastForward) {
            videoLoader.item.releaseFastForward()
        }
        rootWindow.viewerScreenLocked = false
        photoStage.resetPhotoTransform()
        rootWindow.viewerOpen = false
        rootWindow.viewerFromFavorites = false
        rootWindow.viewerPosts = []
        callMethod("animationController", "stopHudTimer", [])
    }

    function seekBy(ms) {
        if (rootWindow.viewerScreenLocked || !rootWindow.vp) return
        const target = rootWindow.vp.position + ms
        const dur = rootWindow.vp.duration > 0 ? rootWindow.vp.duration : target
        rootWindow.vp.position = Math.max(0, Math.min(dur, target))
    }

    function toggleHud() {
        if (rootWindow.viewerScreenLocked) return
        rootWindow.hudVisible = !rootWindow.hudVisible
        if (rootWindow.hudVisible) {
            const timeoutMs = Number(readProp("settingsManager", "idleHideTimeoutMs", 4500)) || 4500
            callMethod("animationController", "startHudTimer", [timeoutMs])
        }
    }

    function handleBack() {
        if (infoPopup.opened) { infoPopup.close(); return true }
        if (toastSnackbar.opened) { toastSnackbar.close(); return true }
        if (undoSnackbar.opened) { undoSnackbar.close(); return true }
        if (rootWindow.viewerScreenLocked) { rootWindow.setScreenLocked(false); return true }
        if (rootWindow.viewerOpen) { closeViewer(); return true }
        if (rootWindow.currentTab !== 0) { rootWindow.currentTab = 0; return true }
        if (!rootWindow.exitArmed) {
            rootWindow.exitArmed = true
            exitTimer.restart()
            return true
        }
        return false
    }

    onClosing: function(close) {
        rootWindow.persistFavoritesNow()
        if (rootWindow.handleBack()) close.accepted = false
    }

    Connections {
        target: Qt.application
        function onStateChanged(state) {
            if (state !== Qt.ApplicationActive) {
                rootWindow.persistFavoritesNow()
                if (rootWindow.clearHistoryOnMinimizeEnabled) {
                    rootWindow.clearSearchHistoryNow()
                }
                if (videoLoader.status === Loader.Ready && videoLoader.item && videoLoader.item.releaseFastForward) {
                    videoLoader.item.releaseFastForward()
                }
                if (rootWindow.vp && Boolean(rootWindow.readProp("settingsManager", "autoPauseOnMinimize", true))) {
                    rootWindow.vp.pause()
                }
                if (rootWindow.autoLockEnabled) {
                    rootWindow.closeViewer()
                    rootWindow.authUnlocked = false
                }
            } else if (state === Qt.ApplicationActive) {
                const sm = rootWindow.resolveCtx("settingsManager")
                if (sm && sm.autoPauseOnMinimize === true && rootWindow.authUnlocked && rootWindow.viewerOpen && rootWindow.viewerIsVideo) {
                    if (rootWindow.vp && Boolean(rootWindow.readProp("settingsManager", "fullscreenAutoplay", true))) {
                        rootWindow.vp.play()
                    }
                }
            }
        }
    }

    Timer {
        id: exitTimer
        interval: 2200
        onTriggered: rootWindow.exitArmed = false
    }

    FolderDialog {
        id: pathFolderDialog
        title: rootWindow.folderTargetKey === "downloadDir"
               ? "Папка скачивания медиа"
               : "Папка локального избранного"
        onAccepted: {
            const chosenPath = rootWindow.fromFileUrl(selectedFolder)
            if (chosenPath.length === 0) return
            const sm = rootWindow.resolveCtx("settingsManager")
            if (rootWindow.folderTargetKey === "downloadDir") {
                if (sm && sm.downloadDir !== undefined) sm.downloadDir = chosenPath
                rootWindow.showToast("Путь обновлён")
            } else if (rootWindow.folderTargetKey === "favoritesMediaDir") {
                if (sm && sm.favoritesMediaDir !== undefined) sm.favoritesMediaDir = chosenPath
                rootWindow.showToast("Путь обновлён")
            }
        }
    }

    FileDialog {
        id: exportFavoritesDialog
        fileMode: FileDialog.SaveFile
        title: "Экспорт избранного (JSON)"
        nameFilters: ["JSON files (*.json)"]
        onAccepted: {
            const pathStr = rootWindow.fromFileUrl(selectedFile)
            if (pathStr.length === 0) return
            rootWindow.persistFavoritesNow()
            const res = rootWindow.callMethod("settingsManager", "exportFavoritesToJsonFile", [pathStr])
            if (res === false) {
                rootWindow.showToast("Ошибка экспорта избранного")
            } else {
                rootWindow.showToast("Избранное экспортировано")
            }
        }
    }

    FileDialog {
        id: importFavoritesDialog
        fileMode: FileDialog.OpenFile
        title: "Импорт избранного (JSON)"
        nameFilters: ["JSON files (*.json)"]
        onAccepted: {
            const pathStr = rootWindow.fromFileUrl(selectedFile)
            if (pathStr.length === 0) return
            const res = rootWindow.callMethod("settingsManager", "importFavoritesFromJsonFile", [pathStr])
            if (res === false) {
                rootWindow.showToast("Ошибка импорта избранного")
            } else {
                rootWindow.syncBackendLists()
                rootWindow.showToast("Избранное импортировано")
            }
        }
    }

    Instantiator {
        active: rootWindow.resolveCtx("themeManager") !== null
        model: 1
        delegate: Connections {
            target: rootWindow.resolveCtx("themeManager")
            ignoreUnknownSignals: true
            function onAppearanceChanged() {
                themeFlashAnim.restart()
            }
        }
    }

    Instantiator {
        active: rootWindow.resolveCtx("rule34Client") !== null
        model: 1
        delegate: Connections {
            target: rootWindow.resolveCtx("rule34Client")
            ignoreUnknownSignals: true
            function onPostsLoadedModels(posts) {
                rootWindow.errorMessage = ""
                rootWindow.errorHint = ""
                rootWindow.allPosts = rootWindow.normalizePosts(posts)
                rootWindow.currentIndex = 0
                rootWindow.applyFilterAndRefresh()
                if (feedGrid) feedGrid.positionViewAtBeginning()
                if (rootWindow.viewerOpen && !rootWindow.viewerFromFavorites) {
                    if (rootWindow.filteredPosts.length > 0) {
                        rootWindow.viewerPosts = rootWindow.filteredPosts.slice()
                        rootWindow.viewerIndex = 0
                        rootWindow.viewerPost = rootWindow.viewerPosts[0]
                    } else {
                        rootWindow.closeViewer()
                    }
                }
                rootWindow.callMethod("animationController", "stopSkeleton", [])
            }
            function onRequestFailed(errorText) {
                const errStr = String(errorText || "Ошибка сети")
                rootWindow.errorMessage = errStr
                rootWindow.errorHint = rootWindow.buildNetworkHint(errStr)
                rootWindow.statusText = "Ошибка сети"
                rootWindow.callMethod("animationController", "stopSkeleton", [])
                rootWindow.updateStatusSummary()
            }
            function onPostMetaLoaded(meta) {
                if (!meta || rootWindow.guestMode) return
                const idStr = String(meta.id || "")
                if (idStr.length > 0) {
                    rootWindow.callMethod("favoritesManager", "setPostMeta", [idStr, meta])
                    const filteredMeta = rootWindow.favoritePostsList.filter(function(p) {
                        return !p || String(p.id) !== idStr
                    })
                    filteredMeta.unshift(meta)
                    rootWindow.favoritePostsList = filteredMeta
                    rootWindow.rebuildFilteredFavorites()
                    if (rootWindow.viewerOpen && rootWindow.viewerFromFavorites) {
                        rootWindow.viewerPosts = rootWindow.buildFavoritesViewerList(rootWindow.filteredFavoritesList)
                        if (rootWindow.viewerIndex >= 0 && rootWindow.viewerIndex < rootWindow.viewerPosts.length) {
                            rootWindow.viewerPost = rootWindow.viewerPosts[rootWindow.viewerIndex]
                        }
                    }
                }
            }
            function onBusyChanged(busy) {
                rootWindow.updateStatusSummary()
            }
        }
    }

    Instantiator {
        active: rootWindow.resolveCtx("searchController") !== null
        model: 1
        delegate: Connections {
            target: rootWindow.resolveCtx("searchController")
            ignoreUnknownSignals: true
            function onBlacklistChanged(tags) {
                rootWindow.syncChipsFromState()
                rootWindow.applyFilterAndRefresh()
            }
        }
    }

    Instantiator {
        active: rootWindow.resolveCtx("appController") !== null
        model: 1
        delegate: Connections {
            target: rootWindow.resolveCtx("appController")
            ignoreUnknownSignals: true
            function onMediaSaved(savedPath) {
                rootWindow.statusText = "Сохранено"
                infoPopup.dialogTitle = "Сохранено"
                infoPopup.dialogBody = "Файл сохранён:\n" + savedPath
                infoPopup.open()
            }
            function onMediaSaveFailed(reason) {
                rootWindow.statusText = "Ошибка сохранения"
                infoPopup.dialogTitle = "Ошибка сохранения"
                infoPopup.dialogBody = String(reason || "Не удалось сохранить файл")
                infoPopup.open()
            }
            function onHistoryChanged() {
                rootWindow.syncBackendLists()
            }
            function onSettingsChanged() {
                rootWindow.syncBackendLists()
            }
        }
    }

    Instantiator {
        active: rootWindow.resolveCtx("favoritesManager") !== null
        model: 1
        delegate: Connections {
            target: rootWindow.resolveCtx("favoritesManager")
            ignoreUnknownSignals: true
            function onFavoritesUpdated() {
                rootWindow.syncBackendLists()
            }
        }
    }

    Instantiator {
        active: rootWindow.resolveCtx("animationController") !== null
        model: 1
        delegate: Connections {
            target: rootWindow.resolveCtx("animationController")
            ignoreUnknownSignals: true
            function onHudHideTimeout() {
                const paused = rootWindow.vp
                               && rootWindow.vp.playbackState === MediaPlayer.PausedState
                if (rootWindow.viewerOpen && !rootWindow.viewerScreenLocked && !paused) {
                    rootWindow.hudVisible = false
                }
            }
        }
    }

    Component.onCompleted: {
        photoStage.resetPhotoTransform()
        syncBackendLists()
        syncChipsFromState()
        const sm = resolveCtx("settingsManager")
        const ac = resolveCtx("appController")
        if (sm) {
            if (ac) {
                if (ac.apiKey !== undefined) apiKeyField.text = String(ac.apiKey || "")
                if (ac.userId !== undefined) userIdField.text = String(ac.userId || "")
            }
            if (sm.startInSearchMode) {
                rootWindow.currentTab = 2
            }
            if (sm.skipWelcomeScreen !== undefined) {
                rootWindow.welcomeDismissed = Boolean(sm.skipWelcomeScreen)
            } else if (rootWindow.historyList.length === 0) {
                rootWindow.welcomeDismissed = false
            }
        }
        triggerSearch("", 0)
    }

    // ---- Crisp vector icons ----
    component VectorIcon: Canvas {
        id: vIcon
        property string kind: "home"
        property color iconColor: rootWindow.textCol
        property real strokeW: 2.0
        implicitWidth: 22
        implicitHeight: 22
        onKindChanged: requestPaint()
        onIconColorChanged: requestPaint()
        onStrokeWChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.strokeStyle = iconColor
            ctx.fillStyle = iconColor
            ctx.lineWidth = strokeW
            ctx.lineCap = "round"
            ctx.lineJoin = "round"

            const w = width
            const h = height
            const cx = w * 0.5
            const cy = h * 0.5

            if (kind === "home") {
                ctx.beginPath()
                ctx.moveTo(w * 0.18, h * 0.48)
                ctx.lineTo(cx, h * 0.18)
                ctx.lineTo(w * 0.82, h * 0.48)
                ctx.stroke()
                ctx.beginPath()
                ctx.rect(w * 0.28, h * 0.48, w * 0.44, h * 0.34)
                ctx.stroke()
            } else if (kind === "heart") {
                ctx.beginPath()
                ctx.moveTo(cx, h * 0.82)
                ctx.bezierCurveTo(w * 0.12, h * 0.58, w * 0.12, h * 0.24, cx, h * 0.36)
                ctx.bezierCurveTo(w * 0.88, h * 0.24, w * 0.88, h * 0.58, cx, h * 0.82)
                ctx.fill()
            } else if (kind === "search") {
                const r = Math.min(w, h) * 0.26
                const ox = cx - w * 0.05
                const oy = cy - h * 0.05
                ctx.beginPath()
                ctx.arc(ox, oy, r, 0, Math.PI * 2)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(ox + r * 0.72, oy + r * 0.72)
                ctx.lineTo(w * 0.82, h * 0.82)
                ctx.stroke()
            } else if (kind === "gear") {
                const outerR = Math.min(w, h) * 0.34
                const innerR = Math.min(w, h) * 0.14
                ctx.beginPath()
                ctx.arc(cx, cy, innerR, 0, Math.PI * 2)
                ctx.stroke()
                ctx.beginPath()
                for (let i = 0; i < 6; ++i) {
                    const ang = (i * Math.PI) / 3
                    const x1 = cx + Math.cos(ang) * (innerR + 2)
                    const y1 = cy + Math.sin(ang) * (innerR + 2)
                    const x2 = cx + Math.cos(ang) * outerR
                    const y2 = cy + Math.sin(ang) * outerR
                    ctx.moveTo(x1, y1)
                    ctx.lineTo(x2, y2)
                }
                ctx.stroke()
            } else if (kind === "prev") {
                ctx.beginPath()
                ctx.moveTo(w * 0.64, h * 0.24)
                ctx.lineTo(w * 0.34, cy)
                ctx.lineTo(w * 0.64, h * 0.76)
                ctx.stroke()
            } else if (kind === "next") {
                ctx.beginPath()
                ctx.moveTo(w * 0.36, h * 0.24)
                ctx.lineTo(w * 0.66, cy)
                ctx.lineTo(w * 0.36, h * 0.76)
                ctx.stroke()
            } else if (kind === "refresh" || kind === "reset") {
                const r = Math.min(w, h) * 0.31
                ctx.beginPath()
                ctx.arc(cx, cy, r, -Math.PI * 0.75, Math.PI * 0.85)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(cx - r * 0.85, cy - r * 0.2)
                ctx.lineTo(cx - r * 0.25, cy - r * 0.2)
                ctx.lineTo(cx - r * 0.55, cy - r * 0.85)
                ctx.closePath()
                ctx.fill()
            } else if (kind === "close") {
                ctx.beginPath()
                ctx.moveTo(w * 0.28, h * 0.28)
                ctx.lineTo(w * 0.72, h * 0.72)
                ctx.moveTo(w * 0.72, h * 0.28)
                ctx.lineTo(w * 0.28, h * 0.72)
                ctx.stroke()
            } else if (kind === "download") {
                ctx.beginPath()
                ctx.moveTo(cx, h * 0.2)
                ctx.lineTo(cx, h * 0.62)
                ctx.moveTo(w * 0.3, h * 0.46)
                ctx.lineTo(cx, h * 0.66)
                ctx.lineTo(w * 0.7, h * 0.46)
                ctx.moveTo(w * 0.24, h * 0.82)
                ctx.lineTo(w * 0.76, h * 0.82)
                ctx.stroke()
            } else if (kind === "play") {
                ctx.beginPath()
                ctx.moveTo(w * 0.32, h * 0.24)
                ctx.lineTo(w * 0.76, cy)
                ctx.lineTo(w * 0.32, h * 0.76)
                ctx.closePath()
                ctx.fill()
            } else if (kind === "pause") {
                ctx.fillRect(w * 0.28, h * 0.24, w * 0.14, h * 0.52)
                ctx.fillRect(w * 0.58, h * 0.24, w * 0.14, h * 0.52)
            } else if (kind === "lock") {
                ctx.beginPath()
                ctx.roundRect(w * 0.24, h * 0.44, w * 0.52, h * 0.38, 4)
                ctx.stroke()
                ctx.beginPath()
                ctx.arc(cx, h * 0.36, w * 0.16, Math.PI, 0, false)
                ctx.lineTo(cx + w * 0.16, h * 0.44)
                ctx.stroke()
            } else if (kind === "unlock") {
                ctx.beginPath()
                ctx.roundRect(w * 0.24, h * 0.44, w * 0.52, h * 0.38, 4)
                ctx.stroke()
                ctx.beginPath()
                ctx.arc(cx + w * 0.06, h * 0.34, w * 0.15, Math.PI * 1.15, Math.PI * 0.15, false)
                ctx.stroke()
            } else if (kind === "volume_on") {
                ctx.beginPath()
                ctx.moveTo(w * 0.18, h * 0.4)
                ctx.lineTo(w * 0.34, h * 0.4)
                ctx.lineTo(w * 0.54, h * 0.24)
                ctx.lineTo(w * 0.54, h * 0.76)
                ctx.lineTo(w * 0.34, h * 0.6)
                ctx.lineTo(w * 0.18, h * 0.6)
                ctx.closePath()
                ctx.fill()
                ctx.beginPath()
                ctx.arc(w * 0.56, cy, w * 0.16, -Math.PI * 0.28, Math.PI * 0.28, false)
                ctx.stroke()
                ctx.beginPath()
                ctx.arc(w * 0.56, cy, w * 0.26, -Math.PI * 0.28, Math.PI * 0.28, false)
                ctx.stroke()
            } else if (kind === "volume_off") {
                ctx.beginPath()
                ctx.moveTo(w * 0.18, h * 0.4)
                ctx.lineTo(w * 0.34, h * 0.4)
                ctx.lineTo(w * 0.54, h * 0.24)
                ctx.lineTo(w * 0.54, h * 0.76)
                ctx.lineTo(w * 0.34, h * 0.6)
                ctx.lineTo(w * 0.18, h * 0.6)
                ctx.closePath()
                ctx.fill()
                ctx.beginPath()
                ctx.moveTo(w * 0.66, h * 0.36)
                ctx.lineTo(w * 0.86, h * 0.64)
                ctx.moveTo(w * 0.86, h * 0.36)
                ctx.lineTo(w * 0.66, h * 0.64)
                ctx.stroke()
            }
        }
    }

    component BlurrableThumb: Item {
        id: bThumb
        property string source: ""
        property bool blurActive: rootWindow.blurPreviewsEnabled
        property real blurStrength: rootWindow.previewBlurStrength
        readonly property int mediaStatus: bThumb.blurActive ? sourceForEffect.status : rawThumb.status

        Image {
            id: rawThumb
            anchors.fill: parent
            source: bThumb.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: 540
            sourceSize.height: 720
            visible: !bThumb.blurActive
            opacity: status === Image.Ready ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 900; easing.type: rootWindow.easingOut } }
        }

        Image {
            id: sourceForEffect
            anchors.fill: parent
            source: bThumb.blurActive ? bThumb.source : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: 540
            sourceSize.height: 720
            visible: false
        }

        MultiEffect {
            id: thumbBlurEffect
            anchors.fill: parent
            visible: bThumb.blurActive && sourceForEffect.status === Image.Ready
            source: sourceForEffect
            blurEnabled: true
            blur: Math.max(0.05, Math.min(0.72, bThumb.blurStrength * 0.65))
            blurMax: 64
            autoPaddingEnabled: false
        }
    }

    // ---- Reusable components ----
    component TouchButton: Button {
        id: tb
        property color bg: rootWindow.surfaceCol
        property color fg: rootWindow.textCol
        property color borderColor: "transparent"
        property real fontScale: 1.0
        property int minPx: 14
        property bool bold: false
        property int radiusSize: 14
        property int hapticMs: 10
        implicitHeight: rootWindow.touchMin
        implicitWidth: Math.max(rootWindow.touchMin,
                                implicitContentWidth + leftPadding + rightPadding)
        leftPadding: 14
        rightPadding: 14
        Accessible.role: Accessible.Button
        Accessible.name: text

        onPressedChanged: {
            if (pressed && tb.hapticMs > 0) {
                rootWindow.hapticTap(tb.hapticMs)
            }
        }

        background: Rectangle {
            radius: tb.radiusSize
            color: tb.bg
            border.width: tb.borderColor === "transparent" ? 0 : 1
            border.color: tb.borderColor
            opacity: !tb.enabled ? 0.42 : (tb.pressed ? 0.82 : 1.0)
            scale: tb.pressed ? 0.96 : 1.0
            Behavior on scale { NumberAnimation { duration: rootWindow.animFast; easing.type: Easing.OutQuad } }
            Behavior on color { ColorAnimation { duration: rootWindow.animNormal; easing.type: rootWindow.easingInOut } }
            Behavior on opacity { NumberAnimation { duration: rootWindow.animFast; easing.type: rootWindow.easingOut } }
        }

        contentItem: Label {
            text: tb.text
            color: tb.fg
            font.family: rootWindow.fontFam
            font.pixelSize: rootWindow.uiPx(tb.fontScale, tb.minPx)
            font.bold: tb.bold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    component TouchField: TextField {
        id: tf
        color: rootWindow.textCol
        placeholderTextColor: rootWindow.mutedCol
        font.family: rootWindow.fontFam
        font.pixelSize: rootWindow.uiPx(1.0, 15)
        implicitHeight: 52
        leftPadding: 16
        rightPadding: 16
        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
        Accessible.role: Accessible.EditableText

        background: Rectangle {
            radius: 14
            color: rootWindow.surfaceCol
            border.width: tf.activeFocus ? 2 : 1
            border.color: tf.activeFocus ? rootWindow.accentCol : rootWindow.strokeCol
            Behavior on border.color { ColorAnimation { duration: rootWindow.animFast; easing.type: rootWindow.easingInOut } }
        }
    }

    component TouchSwitch: Switch {
        id: sw
        implicitHeight: rootWindow.touchMin
        spacing: 12
        Accessible.role: Accessible.CheckBox
        Accessible.name: text

        indicator: Rectangle {
            implicitWidth: 50
            implicitHeight: 28
            x: sw.leftPadding
            y: parent.height * 0.5 - height * 0.5
            radius: 14
            color: sw.checked ? rootWindow.accentCol : Qt.rgba(rootWindow.textCol.r, rootWindow.textCol.g, rootWindow.textCol.b, 0.16)
            border.width: 1
            border.color: sw.checked ? rootWindow.accentCol : rootWindow.strokeCol
            Behavior on color { ColorAnimation { duration: rootWindow.animNormal; easing.type: rootWindow.easingInOut } }

            Rectangle {
                width: 22
                height: 22
                radius: 11
                y: 3
                x: sw.checked ? (parent.width - width - 3) : 3
                color: "#FFFFFF"
                Behavior on x { NumberAnimation { duration: 180; easing.type: rootWindow.easingOut } }
            }
        }

        contentItem: Label {
            text: sw.text
            color: rootWindow.textCol
            font.family: rootWindow.fontFam
            font.pixelSize: rootWindow.uiPx(1.0, 15)
            wrapMode: Text.WordWrap
            verticalAlignment: Text.AlignVCenter
            leftPadding: sw.indicator.width + sw.spacing
        }
    }

    component SettingHintLabel: Label {
        id: shLbl
        property string hintText: ""
        visible: hintText.length > 0
        text: hintText
        color: rootWindow.mutedCol
        font.family: rootWindow.fontFam
        font.pixelSize: rootWindow.uiPx(0.84, 12)
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
        Layout.leftMargin: 62
    }

    component SettingDivider: Rectangle {
        Layout.fillWidth: true
        height: 1
        color: rootWindow.strokeCol
    }

    component SectionCard: Rectangle {
        id: secCard
        property int cardIndex: 0
        property string sectionTitle: ""
        property string sectionSubtitle: ""
        default property alias content: cardCol.data
        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + 28
        radius: 20
        color: rootWindow.surfaceCol
        border.width: 1
        border.color: rootWindow.strokeCol
        opacity: 0.0
        transform: Translate { id: secTranslate; y: 12 }

        ParallelAnimation {
            id: secEnterAnim
            running: true
            PauseAnimation { duration: Math.min(secCard.cardIndex, 5) * 25 }
            NumberAnimation {
                target: secCard
                property: "opacity"
                from: 0.0
                to: 1.0
                duration: rootWindow.animNormal
                easing.type: rootWindow.easingOut
            }
            NumberAnimation {
                target: secTranslate
                property: "y"
                from: 12
                to: 0
                duration: rootWindow.animNormal
                easing.type: rootWindow.easingOut
            }
        }

        ColumnLayout {
            id: cardCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            ColumnLayout {
                visible: secCard.sectionTitle.length > 0 || secCard.sectionSubtitle.length > 0
                Layout.fillWidth: true
                spacing: 3

                Label {
                    visible: secCard.sectionTitle.length > 0
                    text: secCard.sectionTitle
                    color: rootWindow.textCol
                    font.family: rootWindow.fontFam
                    font.pixelSize: rootWindow.uiPx(1.18, 18)
                    font.bold: true
                    Layout.fillWidth: true
                }

                Label {
                    visible: secCard.sectionSubtitle.length > 0
                    text: secCard.sectionSubtitle
                    color: rootWindow.mutedCol
                    font.family: rootWindow.fontFam
                    font.pixelSize: rootWindow.uiPx(0.88, 13)
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }
    }

    // ---- Root ----
    Item {
        id: appRoot
        anchors.fill: parent
        focus: true

        NumberAnimation {
            id: themeFlashAnim
            target: appRoot
            property: "opacity"
            from: 0.6
            to: 1.0
            duration: 180
            easing.type: rootWindow.easingOut
        }

        Rectangle {
            anchors.fill: parent
            color: rootWindow.bgCol
            z: -1000
        }

        readonly property real safeTop: {
            const v = appRoot.SafeArea.margins ? appRoot.SafeArea.margins.top : 0
            return isFinite(v) ? Math.max(0, Math.min(v, 60)) : 0
        }
        readonly property real safeBottom: {
            const v = appRoot.SafeArea.margins ? appRoot.SafeArea.margins.bottom : 0
            return isFinite(v) ? Math.max(0, Math.min(v, 60)) : 0
        }
        readonly property real safeLeft: {
            const v = appRoot.SafeArea.margins ? appRoot.SafeArea.margins.left : 0
            return isFinite(v) ? Math.max(0, Math.min(v, 60)) : 0
        }
        readonly property real safeRight: {
            const v = appRoot.SafeArea.margins ? appRoot.SafeArea.margins.right : 0
            return isFinite(v) ? Math.max(0, Math.min(v, 60)) : 0
        }

        Keys.onReleased: function(event) {
            if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                event.accepted = true
                if (!rootWindow.handleBack()) Qt.quit()
            }
        }

        Loader {
            id: localAuthLoader
            anchors.fill: parent
            z: 150
            active: !rootWindow.authUnlocked
            source: "LocalAuthView.qml"
            onLoaded: {
                if (!item) return
                if (item.pinCode !== undefined) item.pinCode = rootWindow.appPinCode
                if (item.guestPinCode !== undefined) item.guestPinCode = rootWindow.guestPinCode
                if (item.bgCol !== undefined) item.bgCol = rootWindow.bgCol
                if (item.surfaceCol !== undefined) item.surfaceCol = rootWindow.surfaceCol
                if (item.textCol !== undefined) item.textCol = rootWindow.textCol
                if (item.mutedCol !== undefined) item.mutedCol = rootWindow.mutedCol
                if (item.accentCol !== undefined) item.accentCol = rootWindow.accentCol

                if (item.authenticated) {
                    item.authenticated.connect(function(isGuest) {
                        const guestFlag = Boolean(isGuest)
                        rootWindow.guestMode = guestFlag
                        rootWindow.authUnlocked = true
                        if (guestFlag) {
                            rootWindow.favoritesList = []
                            rootWindow.favoritePostsList = []
                            rootWindow.filteredFavoritesList = []
                            rootWindow.historyList = []
                            rootWindow.lastRemovedFav = null
                            rootWindow.favTagFilter = ""
                            rootWindow.favMediaFilter = 0
                            rootWindow.clearSearchHistoryNow()
                            rootWindow.showToast("Гостевой режим открыт")
                        } else {
                            rootWindow.syncBackendLists()
                            rootWindow.showToast("Доступ открыт")
                        }
                        appRoot.forceActiveFocus()
                    })
                }
            }
        }

        Loader {
            id: welcomeLoader
            anchors.fill: parent
            z: 100
            active: rootWindow.authUnlocked && !rootWindow.welcomeDismissed
            source: "WelcomeView.qml"
            onLoaded: {
                if (!item) return
                if (item.insetTop !== undefined) item.insetTop = appRoot.safeTop
                if (item.insetBottom !== undefined) item.insetBottom = appRoot.safeBottom
                if (item.insetLeft !== undefined) item.insetLeft = appRoot.safeLeft
                if (item.insetRight !== undefined) item.insetRight = appRoot.safeRight

                if (item.openFeedRequested) {
                    item.openFeedRequested.connect(function() {
                        rootWindow.welcomeDismissed = true
                        rootWindow.currentTab = 0
                        appRoot.forceActiveFocus()
                    })
                }
                if (item.skipForeverRequested) {
                    item.skipForeverRequested.connect(function() {
                        const sm = rootWindow.resolveCtx("settingsManager")
                        if (sm && sm.skipWelcomeScreen !== undefined) sm.skipWelcomeScreen = true
                        rootWindow.welcomeDismissed = true
                        rootWindow.currentTab = 0
                        appRoot.forceActiveFocus()
                    })
                }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: (rootWindow.isLandscape ? 8 : 10) + appRoot.safeTop
            anchors.bottomMargin: (rootWindow.isLandscape ? 6 : 8) + appRoot.safeBottom
            anchors.leftMargin: (rootWindow.isLandscape ? 16 : 12) + appRoot.safeLeft
            anchors.rightMargin: (rootWindow.isLandscape ? 16 : 12) + appRoot.safeRight
            spacing: rootWindow.isLandscape ? 8 : 10
            visible: rootWindow.authUnlocked && !rootWindow.viewerOpen

            // ---- Top app bar ----
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: rootWindow.isLandscape ? 52 : 60
                radius: 18
                color: rootWindow.surfaceCol
                border.width: 1
                border.color: rootWindow.strokeCol

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 10

                    Rectangle {
                        id: appLogoBadge
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: 12
                        color: Qt.rgba(rootWindow.accentCol.r, rootWindow.accentCol.g, rootWindow.accentCol.b, 0.18)

                        Image {
                            anchors.centerIn: parent
                            source: Qt.resolvedUrl("../assets/Rorno.png")
                            width: 28
                            height: 28
                            fillMode: Image.PreserveAspectFit
                            sourceSize.width: 96
                            sourceSize.height: 96
                        }

                        TapHandler {
                            onDoubleTapped: rootWindow.lockAppNow()
                        }
                    }

                    Label {
                        text: rootWindow.guestMode ? "Rorno • Гость" : "Rorno"
                        color: rootWindow.textCol
                        font.family: rootWindow.fontFam
                        font.pixelSize: rootWindow.uiPx(1.22, 18)
                        font.bold: true
                    }

                    Rectangle {
                        visible: !Boolean(rootWindow.readProp("settingsManager", "hideStatusLabel", false))
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 11
                        color: rootWindow.pillBgCol

                        Label {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            text: rootWindow.statusText
                            color: rootWindow.mutedCol
                            font.family: rootWindow.fontFam
                            font.pixelSize: rootWindow.uiPx(0.88, 13)
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                    Item {
                        visible: Boolean(rootWindow.readProp("settingsManager", "hideStatusLabel", false))
                        Layout.fillWidth: true
                    }

                    TouchButton {
                        text: "?"
                        bold: true
                        fontScale: 1.1
                        minPx: 17
                        radiusSize: 14
                        implicitWidth: 48
                        bg: Qt.rgba(rootWindow.accentCol.r, rootWindow.accentCol.g, rootWindow.accentCol.b, 0.18)
                        fg: rootWindow.accentCol
                        Accessible.name: "Справка и управление"
                        onClicked: {
                            const helpTxt = String(rootWindow.callMethod("hotkeysManager", "helpSectionText", []) || "")
                            const cachePath = String(rootWindow.readProp("appController", "cacheRootPath", ""))
                            const dlPath = rootWindow.isAndroid
                                    ? String(rootWindow.readProp("platformHelper", "publicDownloadsLabel", ""))
                                    : String(rootWindow.readProp("appController", "downloadsPath", ""))
                            infoPopup.dialogTitle = "Справка и управление"
                            infoPopup.dialogBody = helpTxt
                                    + "\n\nКэш: " + cachePath
                                    + "\nЗагрузки: " + dlPath
                            infoPopup.open()
                        }
                    }
                }
            }

            StackLayout {
                id: mainStack
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: rootWindow.currentTab
                transform: Translate { id: tabTranslate; y: 0 }

                // ===== 0. Feed =====
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            TouchField {
                                id: quickSearchField
                                placeholderText: "Теги через пробел, _ для слов, - исключить"
                                text: rootWindow.activeTags
                                Layout.fillWidth: true
                                EnterKey.type: Qt.EnterKeySearch
                                onAccepted: {
                                    appRoot.forceActiveFocus()
                                    rootWindow.triggerSearch(text, 0)
                                }
                            }

                            TouchButton {
                                text: "Найти"
                                bg: rootWindow.accentCol
                                fg: "#FFFFFF"
                                bold: true
                                implicitWidth: 92
                                onClicked: {
                                    appRoot.forceActiveFocus()
                                    rootWindow.triggerSearch(quickSearchField.text, 0)
                                }
                            }
                        }

                        Item {
                            id: feedArea
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            property bool fabVisible: true
                            readonly property bool isRefreshing: Boolean(rootWindow.readProp("rule34Client", "busy", false))

                            GridView {
                                id: feedGrid
                                anchors.fill: parent
                                clip: true
                                flickDeceleration: 1200
                                maximumFlickVelocity: 2400
                                readonly property int cols: rootWindow.isLandscape ? 3 : 2
                                readonly property real gap: 10
                                readonly property real safeGridWidth: width > 0 ? width : Math.max(120, rootWindow.width - 24)
                                cellWidth: Math.max(120, Math.floor((safeGridWidth + gap) / cols))
                                cellHeight: Math.round((cellWidth - gap) * 1.28) + gap
                                currentIndex: rootWindow.currentIndex
                                model: rootWindow.filteredPosts
                                boundsBehavior: Flickable.DragAndOvershootBounds

                                property real pullStartY: 0
                                property bool pullTriggered: false
                                readonly property bool pullReady: (contentY < -75 && pullStartY <= 5) || feedArea.isRefreshing

                                onFlickStarted: {
                                    pullStartY = contentY
                                    pullTriggered = false
                                }

                                onDraggingChanged: {
                                    if (dragging && contentY <= 5) {
                                        pullStartY = contentY
                                    }
                                    if (!dragging && !pullTriggered && contentY < -75 && pullStartY <= 5) {
                                        pullTriggered = true
                                        rootWindow.triggerSearch(rootWindow.activeTags, 0)
                                    }
                                }

                                onContentYChanged: {
                                    if (contentY >= -2 && pullTriggered && !feedArea.isRefreshing) {
                                        pullTriggered = false
                                    }
                                    if (contentY > 120 && !dragging) {
                                        feedArea.fabVisible = false
                                    } else if (contentY <= 60) {
                                        feedArea.fabVisible = true
                                    }
                                }

                                onMovementEnded: {
                                    if (!pullTriggered && contentY < -75 && pullStartY <= 5) {
                                        pullTriggered = true
                                        rootWindow.triggerSearch(rootWindow.activeTags, 0)
                                    }
                                    feedArea.fabVisible = true
                                }

                                onCurrentIndexChanged: {
                                    if (currentIndex >= 0
                                            && currentIndex !== rootWindow.currentIndex
                                            && currentIndex < rootWindow.filteredPosts.length) {
                                        rootWindow.currentIndex = currentIndex
                                        rootWindow.updateStatusSummary()
                                    }
                                }

                                delegate: Item {
                                    id: cardCell
                                    required property var modelData
                                    required property int index
                                    width: feedGrid.cellWidth
                                    readonly property real ratio: {
                                        if (!rootWindow.staggeredMode || !cardCell.modelData) return 1.28
                                        const w = Number(cardCell.modelData.width)
                                        const h = Number(cardCell.modelData.height)
                                        if (isFinite(w) && isFinite(h) && w > 0 && h > 0) {
                                            return Math.max(0.75, Math.min(1.75, h / w))
                                        }
                                        return 1.28
                                    }
                                    height: rootWindow.staggeredMode
                                            ? (Math.round((width - feedGrid.gap) * ratio) + feedGrid.gap)
                                            : feedGrid.cellHeight

                                    readonly property bool isCurrent: rootWindow.currentIndex === cardCell.index
                                    readonly property bool isFav:
                                        (!rootWindow.guestMode && cardCell.modelData)
                                        ? rootWindow.isFavoriteId(cardCell.modelData.id)
                                        : false
                                    property bool cardPressed: false

                                    Rectangle {
                                        id: cardBox
                                        anchors.fill: parent
                                        anchors.rightMargin: feedGrid.gap
                                        anchors.bottomMargin: feedGrid.gap
                                        radius: 18
                                        color: rootWindow.surfaceCol
                                        clip: true
                                        border.width: cardCell.isCurrent ? 2 : 1
                                        border.color: cardCell.isCurrent
                                                      ? rootWindow.accentCol
                                                      : rootWindow.strokeCol
                                        opacity: 0.0
                                        scale: cardCell.cardPressed ? 0.96 : 0.94

                                        Behavior on scale {
                                            NumberAnimation {
                                                duration: cardCell.cardPressed ? 90 : rootWindow.animFast
                                                easing.type: Easing.OutQuad
                                            }
                                        }

                                        ParallelAnimation {
                                            id: cardAppearAnim
                                            running: true
                                            PauseAnimation { duration: Math.min(cardCell.index, 12) * 30 }
                                            NumberAnimation {
                                                target: cardBox
                                                property: "opacity"
                                                from: 0.0
                                                to: 1.0
                                                duration: 220
                                                easing.type: rootWindow.easingOut
                                            }
                                            NumberAnimation {
                                                target: cardBox
                                                property: "scale"
                                                from: 0.94
                                                to: 1.0
                                                duration: 220
                                                easing.type: rootWindow.easingOut
                                            }
                                        }

                                        Rectangle {
                                            id: skeletonPulse
                                            anchors.fill: parent
                                            color: Qt.rgba(rootWindow.textCol.r, rootWindow.textCol.g, rootWindow.textCol.b, 0.08)
                                            visible: thumbImg.mediaStatus !== Image.Ready
                                            opacity: 0.65

                                            SequentialAnimation on opacity {
                                                loops: Animation.Infinite
                                                running: skeletonPulse.visible
                                                NumberAnimation { from: 0.52; to: 0.85; duration: 900; easing.type: rootWindow.easingInOut }
                                                NumberAnimation { from: 0.85; to: 0.52; duration: 900; easing.type: rootWindow.easingInOut }
                                            }
                                        }

                                        BlurrableThumb {
                                            id: thumbImg
                                            anchors.fill: parent
                                            source: {
                                                if (!cardCell.modelData) return ""
                                                const rawUrl = cardCell.modelData.previewUrl || cardCell.modelData.fileUrl || ""
                                                return rootWindow.mediaSourceForUrl(rawUrl)
                                            }
                                        }

                                        Rectangle {
                                            id: vidBadge
                                            visible: cardCell.modelData ? Boolean(cardCell.modelData.isVideo) : false
                                            anchors.top: parent.top
                                            anchors.left: parent.left
                                            anchors.margins: 8
                                            radius: 10
                                            color: "#E6E11D48"
                                            width: vidRow.implicitWidth + 14
                                            height: 28

                                            RowLayout {
                                                id: vidRow
                                                anchors.centerIn: parent
                                                spacing: 4

                                                VectorIcon {
                                                    kind: "play"
                                                    iconColor: "#FFFFFF"
                                                    width: 12
                                                    height: 12
                                                }

                                                Label {
                                                    text: "ВИДЕО"
                                                    color: "#FFFFFF"
                                                    font.family: rootWindow.fontFam
                                                    font.pixelSize: rootWindow.uiPx(0.8, 12)
                                                    font.bold: true
                                                }
                                            }
                                        }

                                        TouchButton {
                                            id: cardFavBtn
                                            visible: !rootWindow.guestMode
                                            anchors.top: parent.top
                                            anchors.right: parent.right
                                            anchors.margins: 4
                                            implicitWidth: 48
                                            implicitHeight: 48
                                            radiusSize: 24
                                            hapticMs: 15
                                            bg: cardCell.isFav ? "#E6E11D48" : "#99000000"
                                            fg: "#FFFFFF"
                                            Accessible.name: cardCell.isFav
                                                             ? "Убрать из избранного"
                                                             : "Добавить в избранное"

                                            SequentialAnimation {
                                                id: favPopAnim
                                                NumberAnimation { target: cardFavBtn; property: "scale"; from: 1.0; to: 1.35; duration: 130; easing.type: Easing.OutBack }
                                                NumberAnimation { target: cardFavBtn; property: "scale"; from: 1.35; to: 1.0; duration: 130; easing.type: Easing.OutBack }
                                            }

                                            contentItem: VectorIcon {
                                                anchors.centerIn: parent
                                                kind: "heart"
                                                iconColor: cardCell.isFav ? "#FFFFFF" : "#F8FAFC"
                                                width: 20
                                                height: 20
                                            }

                                            onClicked: {
                                                rootWindow.currentIndex = cardCell.index
                                                rootWindow.updateStatusSummary()
                                                if (cardCell.modelData) {
                                                    const willBeFav = !cardCell.isFav
                                                    rootWindow.togglePostFavorite(cardCell.modelData)
                                                    if (willBeFav) favPopAnim.restart()
                                                }
                                            }
                                        }

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            height: 50
                                            opacity: thumbImg.mediaStatus === Image.Ready ? 1.0 : 0.0
                                            Behavior on opacity { NumberAnimation { duration: rootWindow.animNormal; easing.type: rootWindow.easingOut } }
                                            gradient: Gradient {
                                                GradientStop { position: 0.0; color: "transparent" }
                                                GradientStop { position: 1.0; color: "#E6000000" }
                                            }

                                            Label {
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                anchors.margins: 8
                                                text: {
                                                    if (!cardCell.modelData) return ""
                                                    const fmt = rootWindow.callMethod("textWindow", "formatPostTags", [cardCell.modelData.tags])
                                                    return (fmt !== undefined && fmt !== null)
                                                            ? String(fmt)
                                                            : String(cardCell.modelData.tags || "")
                                                }
                                                color: "#F8FAFC"
                                                font.family: rootWindow.fontFam
                                                font.pixelSize: rootWindow.uiPx(0.82, 12)
                                                elide: Text.ElideRight
                                            }
                                        }

                                        TapHandler {
                                            onPressedChanged: {
                                                cardCell.cardPressed = pressed
                                                if (pressed) rootWindow.hapticTap(15)
                                            }
                                            onTapped: {
                                                rootWindow.openViewerFromFeed(cardCell.index)
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                id: ptrDrop
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 12
                                width: 44
                                height: 44
                                radius: 22
                                color: rootWindow.surfaceCol
                                border.width: 2
                                border.color: rootWindow.accentCol
                                opacity: (feedGrid.contentY < -20 || feedArea.isRefreshing) ? 1.0 : 0.0
                                scale: feedGrid.pullReady ? 1.0 : (0.65 + 0.35 * Math.min(1.0, Math.max(0.0, -feedGrid.contentY / 75.0)))

                                Behavior on opacity { NumberAnimation { duration: 150; easing.type: rootWindow.easingOut } }
                                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                VectorIcon {
                                    id: ptrIcon
                                    anchors.centerIn: parent
                                    kind: "refresh"
                                    iconColor: rootWindow.accentCol
                                    width: 22
                                    height: 22

                                    RotationAnimator on rotation {
                                        from: 0
                                        to: 360
                                        duration: 850
                                        loops: Animation.Infinite
                                        running: feedArea.isRefreshing || feedGrid.pullReady
                                    }
                                }
                            }

                            SectionCard {
                                cardIndex: 0
                                anchors.centerIn: parent
                                width: Math.min(parent.width - 24, 380)
                                visible: rootWindow.errorMessage.length > 0
                                         && !Boolean(rootWindow.readProp("rule34Client", "busy", false))

                                Label {
                                    text: "Ошибка загрузки"
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(1.12, 17)
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    Layout.fillWidth: true
                                }

                                Label {
                                    text: rootWindow.errorMessage
                                    color: "#FB7185"
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(0.95, 14)
                                    wrapMode: Text.WordWrap
                                    horizontalAlignment: Text.AlignHCenter
                                    Layout.fillWidth: true
                                }

                                Label {
                                    visible: rootWindow.errorHint.length > 0
                                    text: rootWindow.errorHint
                                    color: rootWindow.mutedCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(0.88, 13)
                                    wrapMode: Text.WordWrap
                                    horizontalAlignment: Text.AlignHCenter
                                    Layout.fillWidth: true
                                }

                                TouchButton {
                                    text: "Повторить"
                                    bg: rootWindow.accentCol
                                    fg: "#FFFFFF"
                                    bold: true
                                    Layout.fillWidth: true
                                    onClicked: rootWindow.triggerSearch(rootWindow.activeTags, rootWindow.currentPage)
                                }
                            }

                            SectionCard {
                                cardIndex: 0
                                anchors.centerIn: parent
                                width: Math.min(parent.width - 24, 380)
                                visible: rootWindow.filteredPosts.length === 0
                                         && rootWindow.errorMessage.length === 0
                                         && !Boolean(rootWindow.readProp("rule34Client", "busy", false))

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 54
                                    height: 54
                                    radius: 16
                                    color: Qt.rgba(rootWindow.accentCol.r, rootWindow.accentCol.g, rootWindow.accentCol.b, 0.16)

                                    VectorIcon {
                                        anchors.centerIn: parent
                                        kind: "search"
                                        iconColor: rootWindow.accentCol
                                        width: 26
                                        height: 26
                                    }
                                }

                                Label {
                                    text: "Ничего не найдено"
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(1.12, 17)
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    Layout.fillWidth: true
                                }

                                Label {
                                    text: "Попробуйте другие теги или сбросьте фильтры и чёрный список."
                                    color: rootWindow.mutedCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(0.92, 14)
                                    wrapMode: Text.WordWrap
                                    horizontalAlignment: Text.AlignHCenter
                                    Layout.fillWidth: true
                                }

                                TouchButton {
                                    text: "Сбросить фильтры"
                                    bg: rootWindow.accentCol
                                    fg: "#FFFFFF"
                                    bold: true
                                    Layout.fillWidth: true
                                    onClicked: rootWindow.resetAllFilters()
                                }
                            }

                            Item {
                                id: fabContainer
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 8
                                width: fabBox.width + 12
                                height: fabBox.height + 12
                                opacity: feedArea.fabVisible ? 1.0 : 0.0
                                transform: Translate {
                                    id: fabTranslate
                                    y: feedArea.fabVisible ? 0 : 80
                                    Behavior on y { NumberAnimation { duration: 220; easing.type: rootWindow.easingOut } }
                                }
                                Behavior on opacity { NumberAnimation { duration: 220; easing.type: rootWindow.easingOut } }

                                Canvas {
                                    id: busyRing
                                    anchors.fill: parent
                                    visible: Boolean(rootWindow.readProp("rule34Client", "busy", false))
                                    onPaint: {
                                        const ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        ctx.lineWidth = 3
                                        ctx.strokeStyle = rootWindow.accentCol
                                        ctx.lineCap = "round"
                                        ctx.beginPath()
                                        ctx.arc(width / 2, height / 2, Math.min(width, height) / 2 - 3, 0, Math.PI * 1.35)
                                        ctx.stroke()
                                    }
                                    RotationAnimator on rotation {
                                        from: 0
                                        to: 360
                                        duration: 1200
                                        loops: Animation.Infinite
                                        running: busyRing.visible
                                    }
                                }

                                Rectangle {
                                    id: fabBox
                                    anchors.centerIn: parent
                                    radius: 26
                                    color: Qt.rgba(rootWindow.surfaceCol.r, rootWindow.surfaceCol.g, rootWindow.surfaceCol.b, 0.96)
                                    border.width: 1
                                    border.color: rootWindow.strokeCol
                                    width: fabRow.implicitWidth + 14
                                    height: 56

                                    RowLayout {
                                        id: fabRow
                                        anchors.centerIn: parent
                                        spacing: 6

                                        TouchButton {
                                            id: prevPageBtn
                                            bold: true
                                            radiusSize: 22
                                            implicitWidth: 48
                                            implicitHeight: 48
                                            bg: rootWindow.pillBgCol
                                            enabled: rootWindow.currentPage > 0
                                                     && !Boolean(rootWindow.readProp("rule34Client", "busy", false))
                                            Accessible.name: "Предыдущая страница"
                                            contentItem: VectorIcon {
                                                anchors.centerIn: parent
                                                kind: "prev"
                                                iconColor: prevPageBtn.enabled ? rootWindow.textCol : rootWindow.mutedCol
                                                width: 20
                                                height: 20
                                            }
                                            onClicked: {
                                                pageStepPop.restart()
                                                rootWindow.triggerSearch(rootWindow.activeTags, rootWindow.currentPage - 1)
                                            }
                                        }

                                        Label {
                                            id: pageNumLabel
                                            text: "Стр. " + (rootWindow.currentPage + 1)
                                            color: rootWindow.textCol
                                            font.family: rootWindow.fontFam
                                            font.pixelSize: rootWindow.uiPx(0.95, 14)
                                            font.bold: true
                                            leftPadding: 6
                                            rightPadding: 6

                                            SequentialAnimation {
                                                id: pageNumAnim
                                                NumberAnimation { target: pageNumLabel; property: "opacity"; from: 1.0; to: 0.4; duration: 100; easing.type: rootWindow.easingInOut }
                                                NumberAnimation { target: pageNumLabel; property: "opacity"; from: 0.4; to: 1.0; duration: 100; easing.type: rootWindow.easingInOut }
                                            }
                                            SequentialAnimation {
                                                id: pageScaleAnim
                                                NumberAnimation { target: pageNumLabel; property: "scale"; from: 1.0; to: 1.06; duration: 100; easing.type: rootWindow.easingOut }
                                                NumberAnimation { target: pageNumLabel; property: "scale"; from: 1.06; to: 1.0; duration: 100; easing.type: rootWindow.easingOut }
                                            }
                                        }

                                        Connections {
                                            target: rootWindow
                                            function onCurrentPageChanged() {
                                                pageNumAnim.restart()
                                                pageScaleAnim.restart()
                                            }
                                        }

                                        SequentialAnimation {
                                            id: pageStepPop
                                            NumberAnimation { target: fabBox; property: "scale"; from: 1.0; to: 0.92; duration: 70; easing.type: Easing.OutQuad }
                                            NumberAnimation { target: fabBox; property: "scale"; from: 0.92; to: 1.0; duration: 70; easing.type: Easing.OutQuad }
                                        }

                                        TouchButton {
                                            id: nextPageBtn
                                            bold: true
                                            radiusSize: 22
                                            implicitWidth: 48
                                            implicitHeight: 48
                                            bg: rootWindow.accentCol
                                            fg: "#FFFFFF"
                                            enabled: !Boolean(rootWindow.readProp("rule34Client", "busy", false))
                                            Accessible.name: "Следующая страница"
                                            contentItem: VectorIcon {
                                                anchors.centerIn: parent
                                                kind: "next"
                                                iconColor: "#FFFFFF"
                                                width: 20
                                                height: 20
                                            }
                                            onClicked: {
                                                pageStepPop.restart()
                                                rootWindow.triggerSearch(rootWindow.activeTags, rootWindow.currentPage + 1)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ===== 1. Favorites =====
                ColumnLayout {
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true

                        Label {
                            text: "Избранное"
                            color: rootWindow.textCol
                            font.family: rootWindow.fontFam
                            font.pixelSize: rootWindow.uiPx(1.25, 19)
                            font.bold: true
                            Layout.fillWidth: true
                        }

                        Rectangle {
                            id: favBadge
                            visible: !rootWindow.guestMode
                            radius: 12
                            color: Qt.rgba(rootWindow.accentCol.r, rootWindow.accentCol.g, rootWindow.accentCol.b, 0.18)
                            width: favCountLbl.implicitWidth + 18
                            height: 30

                            SequentialAnimation {
                                id: favBadgeBounce
                                NumberAnimation { target: favBadge; property: "scale"; from: 1.0; to: 1.2; duration: 130; easing.type: Easing.OutBack }
                                NumberAnimation { target: favBadge; property: "scale"; from: 1.2; to: 1.0; duration: 130; easing.type: Easing.OutBack }
                            }

                            Label {
                                id: favCountLbl
                                anchors.centerIn: parent
                                text: rootWindow.filteredFavoritesList.length + "/" + rootWindow.favoritesList.length
                                color: rootWindow.accentCol
                                font.family: rootWindow.fontFam
                                font.pixelSize: rootWindow.uiPx(0.92, 13)
                                font.bold: true
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        visible: !rootWindow.guestMode

                        Repeater {
                            model: [
                                { title: "Все", mode: 0 },
                                { title: "Фото", mode: 1 },
                                { title: "Видео", mode: 2 }
                            ]
                            delegate: TouchButton {
                                id: favFilterBtn
                                required property var modelData
                                readonly property bool activeMode: rootWindow.favMediaFilter === favFilterBtn.modelData.mode
                                Layout.fillWidth: true
                                implicitHeight: 40
                                radiusSize: 12
                                fontScale: 0.9
                                minPx: 13
                                bold: activeMode
                                text: favFilterBtn.modelData.title
                                bg: activeMode ? rootWindow.accentCol : rootWindow.pillBgCol
                                fg: activeMode ? "#FFFFFF" : rootWindow.textCol
                                onClicked: {
                                    rootWindow.favMediaFilter = favFilterBtn.modelData.mode
                                    rootWindow.rebuildFilteredFavorites()
                                }
                            }
                        }
                    }

                    TouchField {
                        id: favSearchField
                        visible: !rootWindow.guestMode
                        Layout.fillWidth: true
                        implicitHeight: 46
                        placeholderText: "Фильтр по тегам или #id в избранном..."
                        text: rootWindow.favTagFilter
                        onTextChanged: {
                            rootWindow.favTagFilter = text
                            rootWindow.rebuildFilteredFavorites()
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        GridView {
                            id: favGrid
                            anchors.fill: parent
                            visible: !rootWindow.guestMode
                            clip: true
                            flickDeceleration: 1200
                            maximumFlickVelocity: 2400
                            readonly property int cols: rootWindow.isLandscape ? 3 : 2
                            readonly property real gap: 10
                            readonly property real safeWidth: width > 0 ? width : Math.max(120, rootWindow.width - 24)
                            cellWidth: Math.max(120, Math.floor((safeWidth + gap) / cols))
                            cellHeight: Math.round((cellWidth - gap) * 1.44) + gap
                            model: rootWindow.filteredFavoritesList
                            boundsBehavior: Flickable.StopAtBounds

                            delegate: Item {
                                id: favCard
                                required property string modelData
                                required property int index
                                width: favGrid.cellWidth
                                height: favGrid.cellHeight

                                readonly property var metaObj: rootWindow.findFavMeta(favCard.modelData)
                                property real swipeDx: 0
                                property bool removing: false

                                ParallelAnimation {
                                    id: favRemoveAnim
                                    onFinished: rootWindow.removeFavoriteWithUndo(favCard.modelData)
                                    NumberAnimation { target: favCard; property: "swipeDx"; to: -120; duration: 220; easing.type: rootWindow.easingOut }
                                    NumberAnimation { target: favBox; property: "opacity"; to: 0.0; duration: 220; easing.type: rootWindow.easingOut }
                                }

                                function triggerRemove() {
                                    if (favCard.removing) return
                                    favCard.removing = true
                                    favRemoveAnim.start()
                                }

                                Rectangle {
                                    id: favBox
                                    anchors.fill: parent
                                    anchors.rightMargin: favGrid.gap
                                    anchors.bottomMargin: favGrid.gap
                                    x: favCard.swipeDx
                                    radius: 18
                                    color: rootWindow.surfaceCol
                                    border.width: 1
                                    border.color: rootWindow.strokeCol
                                    clip: true

                                    ColumnLayout {
                                        anchors.fill: parent
                                        spacing: 0

                                        Item {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            clip: true

                                            BlurrableThumb {
                                                anchors.fill: parent
                                                source: {
                                                    const raw = favCard.metaObj
                                                            ? (favCard.metaObj.previewUrl || favCard.metaObj.fileUrl || "")
                                                            : ""
                                                    return rootWindow.mediaSourceForUrl(raw)
                                                }
                                            }

                                            Rectangle {
                                                visible: favCard.metaObj ? Boolean(favCard.metaObj.isVideo) : false
                                                anchors.top: parent.top
                                                anchors.left: parent.left
                                                anchors.margins: 8
                                                radius: 8
                                                color: "#E6E11D48"
                                                width: favVidRow.implicitWidth + 12
                                                height: 26

                                                RowLayout {
                                                    id: favVidRow
                                                    anchors.centerIn: parent
                                                    spacing: 4

                                                    VectorIcon {
                                                        kind: "play"
                                                        iconColor: "#FFFFFF"
                                                        width: 11
                                                        height: 11
                                                    }

                                                    Label {
                                                        text: "ВИДЕО"
                                                        color: "#FFFFFF"
                                                        font.family: rootWindow.fontFam
                                                        font.pixelSize: rootWindow.uiPx(0.76, 11)
                                                        font.bold: true
                                                    }
                                                }
                                            }

                                            TapHandler {
                                                onTapped: {
                                                    rootWindow.hapticTap(15)
                                                    rootWindow.openViewerFromFilteredFavorites(favCard.index)
                                                }
                                            }

                                            DragHandler {
                                                target: null
                                                yAxis.enabled: false
                                                onTranslationChanged: {
                                                    if (!favCard.removing && translation.x < 0) favCard.swipeDx = translation.x
                                                }
                                                onActiveChanged: {
                                                    if (!active && !favCard.removing) {
                                                        if (favCard.swipeDx <= -90) {
                                                            favCard.triggerRemove()
                                                        } else {
                                                            favCard.swipeDx = 0
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 8
                                            Layout.rightMargin: 6
                                            Layout.topMargin: 6
                                            Layout.bottomMargin: 6
                                            spacing: 4

                                            Label {
                                                text: "#" + favCard.modelData
                                                color: rootWindow.textCol
                                                font.family: rootWindow.fontFam
                                                font.pixelSize: rootWindow.uiPx(0.86, 13)
                                                font.bold: true
                                                wrapMode: Text.NoWrap
                                                Layout.fillWidth: true
                                            }

                                            TouchButton {
                                                text: "Ориг."
                                                fontScale: 0.78
                                                minPx: 12
                                                leftPadding: 8
                                                rightPadding: 8
                                                radiusSize: 10
                                                implicitHeight: 40
                                                bg: rootWindow.accentCol
                                                fg: "#FFFFFF"
                                                onClicked: {
                                                    rootWindow.currentTab = 0
                                                    rootWindow.triggerSearch("id:" + favCard.modelData, 0)
                                                }
                                            }

                                            TouchButton {
                                                radiusSize: 10
                                                implicitWidth: 40
                                                implicitHeight: 40
                                                bg: Qt.rgba(0.88, 0.11, 0.28, 0.22)
                                                fg: "#FB7185"
                                                Accessible.name: "Удалить из избранного"
                                                contentItem: VectorIcon {
                                                    anchors.centerIn: parent
                                                    kind: "close"
                                                    iconColor: "#FB7185"
                                                    width: 16
                                                    height: 16
                                                }
                                                onClicked: favCard.triggerRemove()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Label {
                            anchors.centerIn: parent
                            visible: rootWindow.guestMode || rootWindow.filteredFavoritesList.length === 0
                            text: rootWindow.guestMode
                                  ? "Избранное скрыто в гостевом режиме"
                                  : (rootWindow.favoritesList.length === 0
                                     ? "Список избранного пока пуст"
                                     : "Нет записей по текущему фильтру")
                            color: rootWindow.mutedCol
                            font.family: rootWindow.fontFam
                            font.pixelSize: rootWindow.uiPx(1.0, 15)
                        }
                    }
                }

                // ===== 2. Search =====
                Flickable {
                    contentWidth: width
                    contentHeight: searchCol.implicitHeight + 16
                    clip: true
                    flickDeceleration: 1200
                    maximumFlickVelocity: 2400
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: searchCol
                        width: parent.width
                        spacing: 12

                        SectionCard {
                            cardIndex: 0
                            sectionTitle: "Теги запроса"

                            RowLayout {
                                Layout.fillWidth: true

                                Item { Layout.fillWidth: true }

                                TouchButton {
                                    text: "?"
                                    bold: true
                                    implicitWidth: 48
                                    bg: rootWindow.searchHelpOpen ? rootWindow.accentCol : rootWindow.pillBgCol
                                    fg: rootWindow.searchHelpOpen ? "#FFFFFF" : rootWindow.accentCol
                                    Accessible.name: "Подсказка по мульти-поиску"
                                    onClicked: rootWindow.searchHelpOpen = !rootWindow.searchHelpOpen
                                }

                                TouchButton {
                                    text: "Сбросить всё"
                                    fontScale: 0.88
                                    minPx: 13
                                    bg: rootWindow.pillBgCol
                                    fg: rootWindow.mutedCol
                                    onClicked: resetAllChipsAnim.start()
                                }
                            }

                            Rectangle {
                                visible: rootWindow.searchHelpOpen
                                Layout.fillWidth: true
                                radius: 14
                                color: rootWindow.pillBgCol
                                border.width: 1
                                border.color: rootWindow.strokeCol
                                implicitHeight: searchHelpCol.implicitHeight + 20

                                ColumnLayout {
                                    id: searchHelpCol
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 10
                                    spacing: 4

                                    Label {
                                        text: "Как искать по нескольким тегам:"
                                        color: rootWindow.textCol
                                        font.family: rootWindow.fontFam
                                        font.pixelSize: rootWindow.uiPx(0.92, 14)
                                        font.bold: true
                                    }
                                    Label {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        color: rootWindow.mutedCol
                                        font.family: rootWindow.fontFam
                                        font.pixelSize: rootWindow.uiPx(0.86, 13)
                                        text: "• Несколько тегов через пробел или запятую работают как И: cat blue_hair\n• Составные слова соединяйте нижним подчёркиванием: high_res\n• Чтобы исключить тег, поставьте дефис перед ним: -sketch"
                                    }
                                }
                            }

                            ParallelAnimation {
                                id: resetAllChipsAnim
                                onFinished: rootWindow.resetAllFilters()
                                NumberAnimation { target: tagFlow; property: "scale"; to: 0.8; duration: 180; easing.type: rootWindow.easingOut }
                                NumberAnimation { target: tagFlow; property: "opacity"; to: 0.0; duration: 180; easing.type: rootWindow.easingOut }
                                NumberAnimation { target: blFlow; property: "scale"; to: 0.8; duration: 180; easing.type: rootWindow.easingOut }
                                NumberAnimation { target: blFlow; property: "opacity"; to: 0.0; duration: 180; easing.type: rootWindow.easingOut }
                            }

                            TouchField {
                                id: tagChipInput
                                placeholderText: "Теги через пробел, _ для слов, - исключить + Enter..."
                                Layout.fillWidth: true
                                EnterKey.type: Qt.EnterKeyDone
                                onAccepted: {
                                    rootWindow.addTagChip(text)
                                    text = ""
                                }
                            }

                            Flow {
                                id: tagFlow
                                Layout.fillWidth: true
                                spacing: 8
                                visible: rootWindow.tagChips.length > 0

                                Repeater {
                                    model: rootWindow.tagChips
                                    delegate: Rectangle {
                                        id: tagChipItem
                                        required property string modelData
                                        height: 48
                                        width: chipRow.implicitWidth + 16
                                        radius: 14
                                        color: Qt.rgba(rootWindow.accentCol.r, rootWindow.accentCol.g, rootWindow.accentCol.b, 0.18)
                                        border.width: 1
                                        border.color: rootWindow.accentCol
                                        opacity: 0.0
                                        scale: 0.8

                                        ParallelAnimation {
                                            running: true
                                            NumberAnimation { target: tagChipItem; property: "opacity"; from: 0.0; to: 1.0; duration: rootWindow.animNormal; easing.type: rootWindow.easingOut }
                                            NumberAnimation { target: tagChipItem; property: "scale"; from: 0.8; to: 1.0; duration: rootWindow.animNormal; easing.type: rootWindow.easingOut }
                                        }

                                        ParallelAnimation {
                                            id: removeTagChipAnim
                                            onFinished: rootWindow.removeTagChip(tagChipItem.modelData)
                                            NumberAnimation { target: tagChipItem; property: "scale"; to: 0.7; duration: 160; easing.type: rootWindow.easingOut }
                                            NumberAnimation { target: tagChipItem; property: "opacity"; to: 0.0; duration: 160; easing.type: rootWindow.easingOut }
                                        }

                                        RowLayout {
                                            id: chipRow
                                            anchors.centerIn: parent
                                            spacing: 6

                                            Label {
                                                text: tagChipItem.modelData
                                                color: rootWindow.textCol
                                                font.family: rootWindow.fontFam
                                                font.pixelSize: rootWindow.uiPx(0.95, 14)
                                                font.bold: true
                                            }

                                            Item {
                                                width: 48
                                                height: 48

                                                VectorIcon {
                                                    id: tagCloseIcon
                                                    anchors.centerIn: parent
                                                    kind: "close"
                                                    iconColor: rootWindow.accentCol
                                                    width: 18
                                                    height: 18
                                                    rotation: 0
                                                    Behavior on rotation { NumberAnimation { duration: 180; easing.type: rootWindow.easingOut } }
                                                }

                                                TapHandler {
                                                    onTapped: {
                                                        tagCloseIcon.rotation = 90
                                                        removeTagChipAnim.start()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            TouchButton {
                                text: "Применить и открыть ленту"
                                Layout.fillWidth: true
                                bg: rootWindow.accentCol
                                fg: "#FFFFFF"
                                bold: true
                                onClicked: {
                                    if (tagChipInput.text.trim().length > 0) {
                                        rootWindow.addTagChip(tagChipInput.text)
                                        tagChipInput.text = ""
                                    }
                                    rootWindow.currentTab = 0
                                    rootWindow.triggerSearch(rootWindow.activeTags, 0)
                                }
                            }
                        }

                        SectionCard {
                            cardIndex: 1
                            sectionTitle: "Чёрный список тегов"
                            visible: !Boolean(rootWindow.readProp("settingsManager", "hideBlacklistPanel", false))

                            TouchField {
                                id: blacklistChipInput
                                placeholderText: "Тег чёрного списка + Enter..."
                                Layout.fillWidth: true
                                EnterKey.type: Qt.EnterKeyDone
                                onAccepted: {
                                    rootWindow.addBlacklistChip(text)
                                    text = ""
                                }
                            }

                            Flow {
                                id: blFlow
                                Layout.fillWidth: true
                                spacing: 8
                                visible: rootWindow.blacklistChips.length > 0

                                Repeater {
                                    model: rootWindow.blacklistChips
                                    delegate: Rectangle {
                                        id: blChipItem
                                        required property string modelData
                                        height: 48
                                        width: blRow.implicitWidth + 16
                                        radius: 14
                                        color: Qt.rgba(0.88, 0.11, 0.28, 0.16)
                                        border.width: 1
                                        border.color: "#FB7185"
                                        opacity: 0.0
                                        scale: 0.8

                                        ParallelAnimation {
                                            running: true
                                            NumberAnimation { target: blChipItem; property: "opacity"; from: 0.0; to: 1.0; duration: rootWindow.animNormal; easing.type: rootWindow.easingOut }
                                            NumberAnimation { target: blChipItem; property: "scale"; from: 0.8; to: 1.0; duration: rootWindow.animNormal; easing.type: rootWindow.easingOut }
                                        }

                                        ParallelAnimation {
                                            id: removeBlChipAnim
                                            onFinished: rootWindow.removeBlacklistChip(blChipItem.modelData)
                                            NumberAnimation { target: blChipItem; property: "scale"; to: 0.7; duration: 160; easing.type: rootWindow.easingOut }
                                            NumberAnimation { target: blChipItem; property: "opacity"; to: 0.0; duration: 160; easing.type: rootWindow.easingOut }
                                        }

                                        RowLayout {
                                            id: blRow
                                            anchors.centerIn: parent
                                            spacing: 6

                                            Label {
                                                text: blChipItem.modelData
                                                color: rootWindow.textCol
                                                font.family: rootWindow.fontFam
                                                font.pixelSize: rootWindow.uiPx(0.95, 14)
                                            }

                                            Item {
                                                width: 48
                                                height: 48

                                                VectorIcon {
                                                    id: blCloseIcon
                                                    anchors.centerIn: parent
                                                    kind: "close"
                                                    iconColor: "#FB7185"
                                                    width: 18
                                                    height: 18
                                                    rotation: 0
                                                    Behavior on rotation { NumberAnimation { duration: 180; easing.type: rootWindow.easingOut } }
                                                }

                                                TapHandler {
                                                    onTapped: {
                                                        blCloseIcon.rotation = 90
                                                        removeBlChipAnim.start()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        SectionCard {
                            cardIndex: 2
                            sectionTitle: "История поиска"

                            RowLayout {
                                Layout.fillWidth: true

                                Item { Layout.fillWidth: true }

                                TouchButton {
                                    text: "Очистить"
                                    bg: rootWindow.pillBgCol
                                    fg: rootWindow.mutedCol
                                    enabled: rootWindow.historyList.length > 0
                                    onClicked: rootWindow.clearSearchHistoryNow()
                                }
                            }

                            Label {
                                visible: rootWindow.historyList.length === 0
                                text: "История запросов пуста"
                                color: rootWindow.mutedCol
                                font.family: rootWindow.fontFam
                                font.pixelSize: rootWindow.uiPx(0.95, 14)
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: 8
                                visible: rootWindow.historyList.length > 0

                                Repeater {
                                    model: rootWindow.historyList
                                    delegate: TouchButton {
                                        id: histChip
                                        required property string modelData
                                        required property int index
                                        text: histChip.modelData
                                        bg: rootWindow.pillBgCol
                                        opacity: 0.0
                                        Accessible.name: "Запрос из истории: " + histChip.modelData

                                        SequentialAnimation {
                                            running: true
                                            PauseAnimation { duration: Math.min(histChip.index, 12) * 20 }
                                            NumberAnimation { target: histChip; property: "opacity"; from: 0.0; to: 1.0; duration: rootWindow.animNormal; easing.type: rootWindow.easingOut }
                                        }

                                        onClicked: {
                                            rootWindow.activeTags = histChip.modelData
                                            rootWindow.tagChips = rootWindow.splitTokens(histChip.modelData)
                                            quickSearchField.text = histChip.modelData
                                            rootWindow.currentTab = 0
                                            rootWindow.triggerSearch(histChip.modelData, 0)
                                        }
                                        onPressAndHold: {
                                            rootWindow.hapticTap(20)
                                            rootWindow.historyList = rootWindow.historyList.filter(function(h) {
                                                return h !== histChip.modelData
                                            })
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ===== 3. Settings =====
                Flickable {
                    id: settingsFlickable
                    contentWidth: width
                    contentHeight: settingsCol.implicitHeight + 24
                    clip: true
                    flickDeceleration: 1200
                    maximumFlickVelocity: 2400
                    boundsBehavior: Flickable.StopAtBounds

                    function scrollToCard(targetItem) {
                        if (!targetItem) return
                        const posInContent = targetItem.mapToItem(settingsCol, 0, 0)
                        const topBarOffset = quickAnchorBar.height + 12
                        const desiredY = Math.max(0, Math.min(Math.max(0, contentHeight - height), posInContent.y - topBarOffset))
                        scrollToYAnim.stop()
                        scrollToYAnim.to = desiredY
                        scrollToYAnim.start()
                    }

                    NumberAnimation {
                        id: scrollToYAnim
                        target: settingsFlickable
                        property: "contentY"
                        duration: 240
                        easing.type: rootWindow.easingOut
                    }

                    ColumnLayout {
                        id: settingsCol
                        width: parent.width
                        spacing: 12

                        // Quick section anchors bar
                        Rectangle {
                            id: quickAnchorBar
                            Layout.fillWidth: true
                            implicitHeight: 50
                            radius: 16
                            color: rootWindow.surfaceCol
                            border.width: 1
                            border.color: rootWindow.strokeCol

                            Flickable {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                contentWidth: anchorRow.implicitWidth
                                contentHeight: height
                                clip: true
                                flickDeceleration: 1200
                                boundsBehavior: Flickable.StopAtBounds

                                Row {
                                    id: anchorRow
                                    height: parent.height
                                    spacing: 8

                                    Repeater {
                                        model: [
                                            { label: "Приватность", target: privacySectionCard },
                                            { label: "Темы",        target: appearanceSectionCard },
                                            { label: "Плеер",       target: playerSectionCard },
                                            { label: "Хранилище",   target: storageSectionCard }
                                        ]
                                        delegate: TouchButton {
                                            id: anchorChip
                                            required property var modelData
                                            anchors.verticalCenter: parent.verticalCenter
                                            implicitHeight: 36
                                            radiusSize: 12
                                            fontScale: 0.88
                                            minPx: 13
                                            bold: true
                                            text: anchorChip.modelData.label
                                            bg: Qt.rgba(rootWindow.accentCol.r, rootWindow.accentCol.g, rootWindow.accentCol.b, 0.14)
                                            fg: rootWindow.accentCol
                                            onClicked: settingsFlickable.scrollToCard(anchorChip.modelData.target)
                                        }
                                    }
                                }
                            }
                        }

                        // 1. Безопасность и приватность
                        SectionCard {
                            id: privacySectionCard
                            cardIndex: 0
                            sectionTitle: "Безопасность и приватность"
                            sectionSubtitle: "PIN-код, гостевой доступ, блокировка при сворачивании и защита превью"

                            Label {
                                text: "PIN-код и гостевой режим"
                                color: rootWindow.textCol
                                font.family: rootWindow.fontFam
                                font.pixelSize: rootWindow.uiPx(1.0, 15)
                                font.bold: true
                            }

                            TouchField {
                                id: currentPinInputField
                                placeholderText: "Текущий PIN-код (4 цифры)"
                                echoMode: TextInput.Normal
                                maximumLength: 4
                                inputMethodHints: Qt.ImhDialableCharactersOnly
                                validator: RegularExpressionValidator { regularExpression: /\d{0,4}/ }
                                Layout.fillWidth: true
                            }

                            TouchField {
                                id: nextPinInputField
                                placeholderText: "Новый PIN-код (4 цифры)"
                                echoMode: TextInput.Normal
                                maximumLength: 4
                                inputMethodHints: Qt.ImhDialableCharactersOnly
                                validator: RegularExpressionValidator { regularExpression: /\d{0,4}/ }
                                Layout.fillWidth: true
                            }

                            TouchField {
                                id: confirmPinInputField
                                placeholderText: "Повторите новый PIN-код"
                                echoMode: TextInput.Normal
                                maximumLength: 4
                                inputMethodHints: Qt.ImhDialableCharactersOnly
                                validator: RegularExpressionValidator { regularExpression: /\d{0,4}/ }
                                Layout.fillWidth: true
                            }

                            TouchField {
                                id: guestPinInputField
                                placeholderText: "Ложный / гостевой PIN-код (4 цифры, пусто — выкл.)"
                                text: rootWindow.guestPinCode
                                echoMode: TextInput.Normal
                                maximumLength: 4
                                inputMethodHints: Qt.ImhDialableCharactersOnly
                                validator: RegularExpressionValidator { regularExpression: /\d{0,4}/ }
                                Layout.fillWidth: true
                            }

                            Label {
                                text: "Вход по гостевому PIN скрывает «Избранное» и очищает историю поиска."
                                color: rootWindow.mutedCol
                                font.family: rootWindow.fontFam
                                font.pixelSize: rootWindow.uiPx(0.84, 12)
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            Label {
                                visible: rootWindow.pinSettingsStatus.length > 0
                                text: rootWindow.pinSettingsStatus
                                color: "#FB7185"
                                font.family: rootWindow.fontFam
                                font.pixelSize: rootWindow.uiPx(0.92, 14)
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            TouchButton {
                                text: "Сохранить PIN-коды"
                                Layout.fillWidth: true
                                bg: rootWindow.accentCol
                                fg: "#FFFFFF"
                                bold: true
                                onClicked: {
                                    const ok = rootWindow.changeAppPin(
                                                currentPinInputField.text,
                                                nextPinInputField.text,
                                                confirmPinInputField.text,
                                                guestPinInputField.text)
                                    if (ok) {
                                        currentPinInputField.text = ""
                                        nextPinInputField.text = ""
                                        confirmPinInputField.text = ""
                                        guestPinInputField.text = rootWindow.guestPinCode
                                    }
                                }
                            }

                            SettingDivider {}

                            TouchSwitch {
                                text: "Блюр превью в ленте"
                                Layout.fillWidth: true
                                checked: rootWindow.blurPreviewsEnabled
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.blurFeedPreviews !== undefined) sm.blurFeedPreviews = checked
                                }
                            }

                            SettingHintLabel {
                                hintText: "Размывает карточки в ленте и избранном до открытия просмотра."
                            }

                            RowLayout {
                                visible: rootWindow.blurPreviewsEnabled
                                Layout.fillWidth: true
                                spacing: 10

                                Label {
                                    text: "Сила блюра: " + Math.round(rootWindow.previewBlurStrength * 100) + "%"
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(0.95, 14)
                                }

                                Slider {
                                    id: blurStrengthSlider
                                    Layout.fillWidth: true
                                    implicitHeight: rootWindow.touchMin
                                    from: 0.10
                                    to: 1.00
                                    stepSize: 0.05
                                    value: rootWindow.previewBlurStrength
                                    Accessible.role: Accessible.Slider
                                    Accessible.name: "Сила размытия превью"
                                    handle: Rectangle {
                                        x: blurStrengthSlider.leftPadding + blurStrengthSlider.visualPosition * (blurStrengthSlider.availableWidth - width)
                                        y: blurStrengthSlider.topPadding + (blurStrengthSlider.availableHeight - height) / 2
                                        width: 22
                                        height: 22
                                        radius: 11
                                        color: rootWindow.accentCol
                                        border.width: 2
                                        border.color: "#FFFFFF"
                                        scale: blurStrengthSlider.pressed ? 1.25 : 1.0
                                        Behavior on scale { NumberAnimation { duration: rootWindow.animFast; easing.type: Easing.OutQuad } }
                                    }
                                    onMoved: {
                                        const v = Number(value.toFixed(2))
                                        rootWindow.previewBlurStrength = v
                                        const sm = rootWindow.resolveCtx("settingsManager")
                                        if (sm && sm.blurStrength !== undefined) sm.blurStrength = v
                                    }
                                }
                            }

                            SettingDivider {}

                            TouchSwitch {
                                text: "Автоблокировка при сворачивании"
                                Layout.fillWidth: true
                                checked: rootWindow.autoLockEnabled
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.autoLockOnMinimize !== undefined) sm.autoLockOnMinimize = checked
                                }
                            }

                            SettingHintLabel {
                                hintText: "Закрывает просмотрщик и снова запрашивает PIN при возврате в приложение."
                            }

                            TouchSwitch {
                                text: "Автоочистка истории поиска при сворачивании"
                                Layout.fillWidth: true
                                checked: rootWindow.clearHistoryOnMinimizeEnabled
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.clearHistoryOnMinimize !== undefined) sm.clearHistoryOnMinimize = checked
                                }
                            }

                            SettingHintLabel {
                                hintText: "Стирает сохранённые поисковые запросы при уходе в фон."
                            }
                        }

                        // 2. Внешний вид и сетка
                        SectionCard {
                            id: appearanceSectionCard
                            cardIndex: 1
                            sectionTitle: "Внешний вид и сетка"
                            sectionSubtitle: "Цветовая палитра, размер шрифта, геометрия ленты и стартовый экран"

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: 8
                                rowSpacing: 8

                                Repeater {
                                    model: [
                                        { id: "Midnight",  title: "Midnight",  dark: true,  bg: "#0F1115", surf: "#161B26", acc: "#2563EB" },
                                        { id: "Amoled",    title: "Amoled",    dark: true,  bg: "#000000", surf: "#0B0B0F", acc: "#3B82F6" },
                                        { id: "Crimson",   title: "Crimson",   dark: true,  bg: "#140B0E", surf: "#211116", acc: "#E11D48" },
                                        { id: "Daylight",  title: "Daylight",  dark: false, bg: "#F8FAFC", surf: "#E2E8F0", acc: "#1D4ED8" },
                                        { id: "Emerald",   title: "Emerald",   dark: true,  bg: "#091410", surf: "#11211B", acc: "#10B981" },
                                        { id: "Cyberpunk", title: "Cyberpunk", dark: true,  bg: "#0D0A1A", surf: "#17122B", acc: "#A855F7" },
                                        { id: "Amber",     title: "Amber",     dark: true,  bg: "#12100E", surf: "#1E1A16", acc: "#F59E0B" },
                                        { id: "Nord",      title: "Nord",      dark: true,  bg: "#181C24", surf: "#222834", acc: "#38BDF8" }
                                    ]

                                    delegate: Rectangle {
                                        id: themeCard
                                        required property var modelData
                                        readonly property bool isSel:
                                            rootWindow.currentTheme.toLowerCase() === themeCard.modelData.id.toLowerCase()
                                        Layout.fillWidth: true
                                        implicitHeight: themeCardCol.implicitHeight + 20
                                        radius: 16
                                        color: rootWindow.pillBgCol
                                        border.width: isSel ? 2 : 1
                                        border.color: isSel ? rootWindow.accentCol : rootWindow.strokeCol
                                        Behavior on border.width { NumberAnimation { duration: 140; easing.type: Easing.OutQuad } }

                                        SequentialAnimation {
                                            id: themeTapPop
                                            NumberAnimation { target: themeCard; property: "scale"; from: 1.0; to: 0.96; duration: 70; easing.type: Easing.OutQuad }
                                            NumberAnimation { target: themeCard; property: "scale"; from: 0.96; to: 1.0; duration: 70; easing.type: Easing.OutQuad }
                                        }

                                        ColumnLayout {
                                            id: themeCardCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 10
                                            spacing: 8

                                            RowLayout {
                                                spacing: 6

                                                Rectangle { width: 18; height: 18; radius: 9; color: themeCard.modelData.bg; border.width: 1; border.color: rootWindow.strokeCol }
                                                Rectangle { width: 18; height: 18; radius: 9; color: themeCard.modelData.surf; border.width: 1; border.color: rootWindow.strokeCol }
                                                Rectangle { width: 18; height: 18; radius: 9; color: themeCard.modelData.acc }
                                            }

                                            Label {
                                                text: themeCard.modelData.title
                                                color: isSel ? rootWindow.accentCol : rootWindow.textCol
                                                font.family: rootWindow.fontFam
                                                font.pixelSize: rootWindow.uiPx(0.98, 15)
                                                font.bold: isSel
                                            }
                                        }

                                        TapHandler {
                                            onTapped: {
                                                rootWindow.hapticTap(10)
                                                themeTapPop.restart()
                                                rootWindow.callMethod("settingsManager", "setThemeAndDark",
                                                                      [themeCard.modelData.id, themeCard.modelData.dark])
                                                const tm = rootWindow.resolveCtx("themeManager")
                                                if (tm) {
                                                    if (tm.themeName !== undefined) tm.themeName = themeCard.modelData.id
                                                    if (tm.darkMode !== undefined) tm.darkMode = themeCard.modelData.dark
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            SettingDivider {}

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Label {
                                    text: "Шрифт: " + rootWindow.basePt + " pt"
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(0.98, 15)
                                }

                                Slider {
                                    id: fontSizeSlider
                                    Layout.fillWidth: true
                                    implicitHeight: rootWindow.touchMin
                                    from: 10
                                    to: 24
                                    stepSize: 1
                                    value: rootWindow.basePt
                                    Accessible.role: Accessible.Slider
                                    Accessible.name: "Размер шрифта"
                                    handle: Rectangle {
                                        x: fontSizeSlider.leftPadding + fontSizeSlider.visualPosition * (fontSizeSlider.availableWidth - width)
                                        y: fontSizeSlider.topPadding + (fontSizeSlider.availableHeight - height) / 2
                                        width: 22
                                        height: 22
                                        radius: 11
                                        color: rootWindow.accentCol
                                        border.width: 2
                                        border.color: "#FFFFFF"
                                        scale: fontSizeSlider.pressed ? 1.25 : 1.0
                                        Behavior on scale { NumberAnimation { duration: rootWindow.animFast; easing.type: Easing.OutQuad } }
                                    }
                                    onMoved: {
                                        const sm = rootWindow.resolveCtx("settingsManager")
                                        if (sm && sm.fontSizePt !== undefined) sm.fontSizePt = Math.round(value)
                                    }
                                }

                                Label {
                                    text: "Aa"
                                    color: rootWindow.accentCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(1.12, 17)
                                    font.bold: true
                                }
                            }

                            SettingDivider {}

                            TouchSwitch {
                                text: "Каскадная сетка (оригинальные пропорции)"
                                Layout.fillWidth: true
                                checked: rootWindow.staggeredMode
                                onToggled: {
                                    rootWindow.staggeredMode = checked
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.staggeredMode !== undefined) sm.staggeredMode = checked
                                }
                            }

                            SettingHintLabel {
                                hintText: "Подстраивает высоту карточек в ленте под пропорции каждого поста."
                            }

                            TouchSwitch {
                                text: "Пропускать экран приветствия"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "skipWelcomeScreen", false))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.skipWelcomeScreen !== undefined) sm.skipWelcomeScreen = checked
                                    rootWindow.welcomeDismissed = checked
                                }
                            }

                            SettingHintLabel {
                                hintText: "Открывает приложение сразу в основном интерфейсе без приветствия."
                            }
                        }

                        // 3. Лента и поиск
                        SectionCard {
                            id: feedSearchSectionCard
                            cardIndex: 2
                            sectionTitle: "Лента и поиск"
                            sectionSubtitle: "Объём выдачи, режим запуска и скрытие служебных панелей"

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Label {
                                    text: "Лимит: " + Math.round(pageLimitSlider.value)
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(0.98, 15)
                                }

                                Slider {
                                    id: pageLimitSlider
                                    Layout.fillWidth: true
                                    implicitHeight: rootWindow.touchMin
                                    from: 10
                                    to: 100
                                    stepSize: 5
                                    value: Number(rootWindow.readProp("settingsManager", "pageLimit", 40)) || 40
                                    Accessible.role: Accessible.Slider
                                    Accessible.name: "Постов на странице"
                                    handle: Rectangle {
                                        x: pageLimitSlider.leftPadding + pageLimitSlider.visualPosition * (pageLimitSlider.availableWidth - width)
                                        y: pageLimitSlider.topPadding + (pageLimitSlider.availableHeight - height) / 2
                                        width: 22
                                        height: 22
                                        radius: 11
                                        color: rootWindow.accentCol
                                        border.width: 2
                                        border.color: "#FFFFFF"
                                        scale: pageLimitSlider.pressed ? 1.25 : 1.0
                                        Behavior on scale { NumberAnimation { duration: rootWindow.animFast; easing.type: Easing.OutQuad } }
                                    }
                                    onMoved: {
                                        const sm = rootWindow.resolveCtx("settingsManager")
                                        if (sm && sm.pageLimit !== undefined) sm.pageLimit = Math.round(value)
                                    }
                                }
                            }

                            SettingDivider {}

                            TouchSwitch {
                                text: "Запускать сразу во вкладке «Поиск»"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "startInSearchMode", false))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.startInSearchMode !== undefined) sm.startInSearchMode = checked
                                }
                            }

                            TouchSwitch {
                                text: "Скрывать строку состояния в шапке"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "hideStatusLabel", false))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.hideStatusLabel !== undefined) sm.hideStatusLabel = checked
                                }
                            }

                            TouchSwitch {
                                text: "Скрывать панель чёрного списка"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "hideBlacklistPanel", false))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.hideBlacklistPanel !== undefined) sm.hideBlacklistPanel = checked
                                }
                            }

                            TouchSwitch {
                                text: "Скрывать блок учётных данных API"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "hideCredsPanel", false))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.hideCredsPanel !== undefined) sm.hideCredsPanel = checked
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                visible: !Boolean(rootWindow.readProp("settingsManager", "hideCredsPanel", false))

                                SettingDivider {}

                                Label {
                                    text: "Учётные данные API"
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(1.0, 15)
                                    font.bold: true
                                }

                                TouchField {
                                    id: apiKeyField
                                    placeholderText: "API Key"
                                    echoMode: TextInput.Password
                                    Layout.fillWidth: true
                                }

                                TouchField {
                                    id: userIdField
                                    placeholderText: "User ID"
                                    Layout.fillWidth: true
                                }

                                Rectangle {
                                    id: saveCredsFlash
                                    Layout.fillWidth: true
                                    height: 50
                                    radius: 14
                                    color: "transparent"

                                    SequentialAnimation {
                                        id: saveCredsAnim
                                        ColorAnimation { target: saveCredsFlash; property: "color"; from: rootWindow.accentCol; to: "transparent"; duration: rootWindow.animNormal; easing.type: rootWindow.easingInOut }
                                    }

                                    TouchButton {
                                        anchors.fill: parent
                                        text: "Сохранить ключи"
                                        bg: rootWindow.accentCol
                                        fg: "#FFFFFF"
                                        bold: true
                                        onClicked: {
                                            rootWindow.callMethod("appController", "setCredentials",
                                                                  [apiKeyField.text, userIdField.text])
                                            rootWindow.statusText = "Ключи сохранены"
                                            saveCredsAnim.restart()
                                        }
                                    }
                                }
                            }
                        }

                        // 4. Видеоплеер и воспроизведение
                        SectionCard {
                            id: playerSectionCard
                            cardIndex: 3
                            sectionTitle: "Видеоплеер и воспроизведение"
                            sectionSubtitle: "Автозапуск, цикл, звук, поведение в фоне и шаг перемотки"

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Label {
                                    text: "Шаг перемотки видео: " + rootWindow.seekStepSec + " сек"
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(0.98, 15)
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: [5, 10, 15]
                                        delegate: TouchButton {
                                            id: stepBtn
                                            required property int modelData
                                            readonly property bool sel: rootWindow.seekStepSec === stepBtn.modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 42
                                            text: stepBtn.modelData + " сек"
                                            bold: sel
                                            bg: sel ? rootWindow.accentCol : rootWindow.pillBgCol
                                            fg: sel ? "#FFFFFF" : rootWindow.textCol
                                            onClicked: {
                                                const sm = rootWindow.resolveCtx("settingsManager")
                                                if (sm && sm.seekStepSeconds !== undefined) sm.seekStepSeconds = stepBtn.modelData
                                            }
                                        }
                                    }
                                }
                            }

                            SettingDivider {}

                            TouchSwitch {
                                text: "Автоплей в полноэкранном режиме"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "fullscreenAutoplay", true))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.fullscreenAutoplay !== undefined) sm.fullscreenAutoplay = checked
                                }
                            }

                            TouchSwitch {
                                text: "Зацикливать видео"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "loopVideos", true))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.loopVideos !== undefined) sm.loopVideos = checked
                                }
                            }

                            TouchSwitch {
                                text: "Запуск видео без звука (Mute)"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "startMuted", false))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.startMuted !== undefined) sm.startMuted = checked
                                }
                            }

                            SettingHintLabel {
                                hintText: "Включает беззвучный старт; звук можно переключить кнопкой в плеере."
                            }

                            TouchSwitch {
                                text: "Автопауза при сворачивании"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "autoPauseOnMinimize", true))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.autoPauseOnMinimize !== undefined) sm.autoPauseOnMinimize = checked
                                }
                            }
                        }

                        // 5. Хранилище, пути и резервная копия
                        SectionCard {
                            id: storageSectionCard
                            cardIndex: 4
                            sectionTitle: "Хранилище, пути и резервная копия"
                            sectionSubtitle: "Папки медиа, локальное избранное, экспорт/импорт JSON и кэш"

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Label {
                                    text: "Папка скачивания медиа"
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(1.0, 15)
                                    font.bold: true
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Item {
                                        Layout.fillWidth: true
                                        implicitHeight: dlPathLabel.implicitHeight
                                        clip: true

                                        Label {
                                            id: dlPathLabel
                                            width: parent.width
                                            text: "Путь: " + rootWindow.currentDownloadDir
                                            color: rootWindow.mutedCol
                                            font.family: rootWindow.fontFam
                                            font.pixelSize: rootWindow.uiPx(0.88, 13)
                                            wrapMode: Text.WrapAnywhere
                                            maximumLineCount: 2
                                            elide: Text.ElideMiddle
                                        }

                                        TapHandler {
                                            onLongPressed: {
                                                rootWindow.hapticTap(15)
                                                infoPopup.dialogTitle = "Путь скачивания медиа"
                                                infoPopup.dialogBody = rootWindow.currentDownloadDir
                                                infoPopup.open()
                                            }
                                        }
                                    }

                                    TouchButton {
                                        radiusSize: 12
                                        implicitWidth: 48
                                        implicitHeight: 48
                                        bg: rootWindow.pillBgCol
                                        fg: rootWindow.mutedCol
                                        Accessible.name: "Сбросить путь скачивания по умолчанию"
                                        contentItem: VectorIcon {
                                            anchors.centerIn: parent
                                            kind: "reset"
                                            iconColor: rootWindow.mutedCol
                                            width: 18
                                            height: 18
                                        }
                                        onClicked: rootWindow.resetPathToDefault("downloadDir")
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    TouchButton {
                                        text: "Изменить"
                                        Layout.fillWidth: true
                                        bg: rootWindow.accentCol
                                        fg: "#FFFFFF"
                                        bold: true
                                        onClicked: rootWindow.openFolderPicker("downloadDir", rootWindow.currentDownloadDir)
                                    }

                                    TouchButton {
                                        text: "Открыть"
                                        Layout.fillWidth: true
                                        bg: rootWindow.pillBgCol
                                        onClicked: rootWindow.openPathExternally(rootWindow.currentDownloadDir)
                                    }
                                }
                            }

                            SettingDivider {}

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Label {
                                    text: "Папка локального избранного"
                                    color: rootWindow.textCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(1.0, 15)
                                    font.bold: true
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Item {
                                        Layout.fillWidth: true
                                        implicitHeight: favPathLabel.implicitHeight
                                        clip: true

                                        Label {
                                            id: favPathLabel
                                            width: parent.width
                                            text: "Путь: " + rootWindow.currentFavoritesMediaDir
                                            color: rootWindow.mutedCol
                                            font.family: rootWindow.fontFam
                                            font.pixelSize: rootWindow.uiPx(0.88, 13)
                                            wrapMode: Text.WrapAnywhere
                                            maximumLineCount: 2
                                            elide: Text.ElideMiddle
                                        }

                                        TapHandler {
                                            onLongPressed: {
                                                rootWindow.hapticTap(15)
                                                infoPopup.dialogTitle = "Путь локального избранного"
                                                infoPopup.dialogBody = rootWindow.currentFavoritesMediaDir
                                                infoPopup.open()
                                            }
                                        }
                                    }

                                    TouchButton {
                                        radiusSize: 12
                                        implicitWidth: 48
                                        implicitHeight: 48
                                        bg: rootWindow.pillBgCol
                                        fg: rootWindow.mutedCol
                                        Accessible.name: "Сбросить путь локального избранного по умолчанию"
                                        contentItem: VectorIcon {
                                            anchors.centerIn: parent
                                            kind: "reset"
                                            iconColor: rootWindow.mutedCol
                                            width: 18
                                            height: 18
                                        }
                                        onClicked: rootWindow.resetPathToDefault("favoritesMediaDir")
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    TouchButton {
                                        text: "Изменить"
                                        Layout.fillWidth: true
                                        bg: rootWindow.accentCol
                                        fg: "#FFFFFF"
                                        bold: true
                                        onClicked: rootWindow.openFolderPicker("favoritesMediaDir", rootWindow.currentFavoritesMediaDir)
                                    }

                                    TouchButton {
                                        text: "Открыть"
                                        Layout.fillWidth: true
                                        bg: rootWindow.pillBgCol
                                        onClicked: rootWindow.openPathExternally(rootWindow.currentFavoritesMediaDir)
                                    }
                                }
                            }

                            SettingDivider {}

                            TouchSwitch {
                                text: "Мгновенное сохранение без диалога"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "instantSaveWithoutDialog", false))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.instantSaveWithoutDialog !== undefined) sm.instantSaveWithoutDialog = checked
                                }
                            }

                            SettingHintLabel {
                                hintText: "Сохраняет файл напрямую в выбранную папку без лишних подтверждений."
                            }

                            TouchSwitch {
                                text: "Сохранять медиа избранного локально"
                                Layout.fillWidth: true
                                checked: Boolean(rootWindow.readProp("settingsManager", "saveFavoritesLocalMedia", false))
                                onToggled: {
                                    const sm = rootWindow.resolveCtx("settingsManager")
                                    if (sm && sm.saveFavoritesLocalMedia !== undefined) sm.saveFavoritesLocalMedia = checked
                                }
                            }

                            SettingHintLabel {
                                hintText: "Копирует файлы добавленных в избранное постов в локальную папку."
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                visible: !rootWindow.guestMode

                                TouchButton {
                                    text: "Экспорт (JSON)"
                                    Layout.fillWidth: true
                                    fontScale: 0.88
                                    minPx: 13
                                    bg: rootWindow.pillBgCol
                                    onClicked: exportFavoritesDialog.open()
                                }

                                TouchButton {
                                    text: "Импорт (JSON)"
                                    Layout.fillWidth: true
                                    fontScale: 0.88
                                    minPx: 13
                                    bg: rootWindow.pillBgCol
                                    onClicked: importFavoritesDialog.open()
                                }
                            }

                            SettingDivider {}

                            Label {
                                text: "Занято кэшем: "
                                      + (Number(rootWindow.readProp("mediaCache", "totalSizeBytes", 0)) / 1048576.0).toFixed(2)
                                      + " МБ"
                                color: rootWindow.mutedCol
                                font.family: rootWindow.fontFam
                                font.pixelSize: rootWindow.uiPx(0.98, 15)
                            }

                            TouchButton {
                                text: "Очистить кэш"
                                Layout.fillWidth: true
                                bg: rootWindow.pillBgCol
                                onClicked: {
                                    rootWindow.callMethod("mediaCache", "clearCache", [])
                                    rootWindow.callMethod("settingsManager", "clearMediaCacheFiles", [])
                                    rootWindow.statusText = "Кэш очищен"
                                }
                            }
                        }

                        // 6. О приложении
                        SectionCard {
                            id: aboutSectionCard
                            cardIndex: 5
                            sectionTitle: "О приложении"
                            sectionSubtitle: "Версия, лицензия и быстрые ссылки"

                            Label {
                                text: "Rorno (Rule34App) • Клиент для rule34.xxx\nПлатформа: Qt Quick / QML • Лицензия: MIT"
                                color: rootWindow.mutedCol
                                font.family: rootWindow.fontFam
                                font.pixelSize: rootWindow.uiPx(0.94, 14)
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                TouchButton {
                                    text: "rule34.xxx"
                                    Layout.fillWidth: true
                                    bg: rootWindow.pillBgCol
                                    onClicked: Qt.openUrlExternally("https://rule34.xxx")
                                }

                                TouchButton {
                                    text: "GitHub"
                                    Layout.fillWidth: true
                                    bg: rootWindow.pillBgCol
                                    onClicked: Qt.openUrlExternally("https://github.com")
                                }
                            }
                        }
                    }
                }
            }

            Connections {
                target: rootWindow
                function onCurrentTabChanged() {
                    tabSwitchAnim.restart()
                }
            }

            ParallelAnimation {
                id: tabSwitchAnim
                NumberAnimation {
                    target: mainStack
                    property: "opacity"
                    from: 0.0
                    to: 1.0
                    duration: rootWindow.animNormal
                    easing.type: rootWindow.easingOut
                }
                NumberAnimation {
                    target: tabTranslate
                    property: "y"
                    from: 8
                    to: 0
                    duration: rootWindow.animNormal
                    easing.type: rootWindow.easingOut
                }
            }

            // ---- Bottom nav ----
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: rootWindow.isLandscape ? 60 : 72
                radius: 22
                color: rootWindow.surfaceCol
                border.width: 1
                border.color: rootWindow.strokeCol

                RowLayout {
                    id: navRow
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4

                    Repeater {
                        id: navRepeater
                        model: [
                            { iconKind: "home",   label: "Лента",     idx: 0 },
                            { iconKind: "heart",  label: "Избранное", idx: 1 },
                            { iconKind: "search", label: "Поиск",     idx: 2 },
                            { iconKind: "gear",   label: "Настройки", idx: 3 }
                        ]

                        delegate: TouchButton {
                            id: navBtn
                            required property var modelData
                            readonly property bool selected: rootWindow.currentTab === navBtn.modelData.idx
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            leftPadding: 4
                            rightPadding: 4
                            radiusSize: 16
                            bg: navBtn.selected
                                ? Qt.rgba(rootWindow.accentCol.r, rootWindow.accentCol.g, rootWindow.accentCol.b, 0.22)
                                : "transparent"
                            Accessible.name: navBtn.modelData.label
                            onClicked: {
                                navIconPop.restart()
                                rootWindow.currentTab = navBtn.modelData.idx
                            }

                            contentItem: ColumnLayout {
                                spacing: 3

                                VectorIcon {
                                    id: navIconLbl
                                    kind: navBtn.modelData.iconKind
                                    iconColor: navBtn.selected ? rootWindow.accentCol : rootWindow.mutedCol
                                    width: 22
                                    height: 22
                                    Layout.alignment: Qt.AlignHCenter
                                    Behavior on iconColor { ColorAnimation { duration: 150; easing.type: rootWindow.easingInOut } }

                                    SequentialAnimation {
                                        id: navIconPop
                                        NumberAnimation { target: navIconLbl; property: "scale"; from: 1.0; to: 1.12; duration: 90; easing.type: rootWindow.easingOut }
                                        NumberAnimation { target: navIconLbl; property: "scale"; from: 1.12; to: 1.0; duration: 90; easing.type: rootWindow.easingOut }
                                    }
                                }

                                Label {
                                    text: navBtn.modelData.label
                                    color: navBtn.selected ? rootWindow.accentCol : rootWindow.mutedCol
                                    font.family: rootWindow.fontFam
                                    font.pixelSize: rootWindow.uiPx(0.84, 12)
                                    font.bold: navBtn.selected
                                    Layout.alignment: Qt.AlignHCenter
                                    elide: Text.ElideRight
                                    Behavior on color { ColorAnimation { duration: 150; easing.type: rootWindow.easingInOut } }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: m3Indicator
                    height: 3
                    radius: 1.5
                    y: parent.height - 5
                    color: rootWindow.accentCol
                    readonly property real slotWidth: navRow.width / 4.0
                    x: navRow.x + rootWindow.currentTab * slotWidth + slotWidth * 0.25
                    width: slotWidth * 0.5
                    Behavior on x { NumberAnimation { duration: 180; easing.type: rootWindow.easingOut } }
                    Behavior on width { NumberAnimation { duration: 180; easing.type: rootWindow.easingOut } }
                }
            }
        }

        // ---------- Fullscreen viewer ----------
        Rectangle {
            id: fullViewerOverlay
            anchors.fill: parent
            z: 50
            visible: rootWindow.viewerOpen
            color: "#000000"
            clip: true
            opacity: rootWindow.viewerOpen ? 1.0 : 0.0
            scale: rootWindow.viewerOpen ? 1.0 : 0.96

            Behavior on opacity {
                NumberAnimation {
                    duration: rootWindow.viewerOpen ? 240 : 180
                    easing.type: rootWindow.viewerOpen ? rootWindow.easingOut : Easing.InQuad
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: rootWindow.viewerOpen ? 240 : 180
                    easing.type: rootWindow.viewerOpen ? rootWindow.easingOut : Easing.InQuad
                }
            }

            ParallelAnimation {
                id: viewerSlideAnim
                property int direction: 1
                NumberAnimation {
                    target: viewerContentTranslate
                    property: "x"
                    from: viewerSlideAnim.direction * 40
                    to: 0
                    duration: 220
                    easing.type: rootWindow.easingOut
                }
                NumberAnimation {
                    target: viewerContentWrap
                    property: "opacity"
                    from: 0.5
                    to: 1.0
                    duration: 220
                    easing.type: rootWindow.easingOut
                }
            }

            Item {
                id: viewerContentWrap
                anchors.fill: parent
                transform: Translate { id: viewerContentTranslate; x: 0 }

                Item {
                    id: photoStage
                    anchors.fill: parent
                    visible: !rootWindow.viewerIsVideo
                    readonly property bool isZoomed: viewerImage.scale > 1.04 || scaleAnim.running

                    function clampPan() {
                        const s = viewerImage.scale
                        if (s <= 1.005) {
                            viewerImage.x = 0
                            viewerImage.y = 0
                            return
                        }
                        const maxX = Math.max(0, (photoStage.width * s - photoStage.width) * 0.5)
                        const maxY = Math.max(0, (photoStage.height * s - photoStage.height) * 0.5)
                        viewerImage.x = Math.max(-maxX, Math.min(maxX, viewerImage.x))
                        viewerImage.y = Math.max(-maxY, Math.min(maxY, viewerImage.y))
                    }

                    function animateTo(targetScale, targetX, targetY) {
                        scaleAnim.stop()
                        panXAnim.stop()
                        panYAnim.stop()
                        scaleAnim.to = targetScale
                        panXAnim.to = targetX
                        panYAnim.to = targetY
                        scaleAnim.start()
                        panXAnim.start()
                        panYAnim.start()
                    }

                    function resetPhotoTransform() {
                        scaleAnim.stop()
                        panXAnim.stop()
                        panYAnim.stop()
                        viewerImage.scale = 1.0
                        viewerImage.x = 0
                        viewerImage.y = 0
                    }

                    NumberAnimation {
                        id: scaleAnim
                        target: viewerImage
                        property: "scale"
                        duration: 220
                        easing.type: rootWindow.easingOut
                        onFinished: {
                            if (viewerImage.scale <= 1.04) {
                                viewerImage.scale = 1.0
                                viewerImage.x = 0
                                viewerImage.y = 0
                            }
                        }
                    }

                    NumberAnimation {
                        id: panXAnim
                        target: viewerImage
                        property: "x"
                        duration: 220
                        easing.type: rootWindow.easingOut
                    }

                    NumberAnimation {
                        id: panYAnim
                        target: viewerImage
                        property: "y"
                        duration: 220
                        easing.type: rootWindow.easingOut
                    }

                    Image {
                        id: viewerImage
                        width: photoStage.width
                        height: photoStage.height
                        x: 0
                        y: 0
                        rotation: 0
                        source: {
                            if (!rootWindow.viewerPost || rootWindow.viewerIsVideo) return ""
                            const rawUrl = rootWindow.viewerPost.fileUrl || rootWindow.viewerPost.previewUrl || ""
                            return rootWindow.mediaSourceForUrl(rawUrl)
                        }
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        cache: true
                        sourceSize.width: 2048
                        sourceSize.height: 2048
                        transformOrigin: Item.Center
                        scale: 1.0
                    }

                    PinchHandler {
                        id: photoPinch
                        target: null
                        enabled: !rootWindow.viewerScreenLocked
                        minimumScale: 1.0
                        maximumScale: 4.0
                        property real startScale: 1.0
                        property real startX: 0
                        property real startY: 0

                        onActiveChanged: {
                            if (active) {
                                scaleAnim.stop()
                                panXAnim.stop()
                                panYAnim.stop()
                                startScale = viewerImage.scale
                                startX = viewerImage.x
                                startY = viewerImage.y
                            } else {
                                if (viewerImage.scale <= 1.04) {
                                    photoStage.resetPhotoTransform()
                                } else {
                                    const clampedS = Math.max(1.0, Math.min(4.0, viewerImage.scale))
                                    const maxX = Math.max(0, (photoStage.width * clampedS - photoStage.width) * 0.5)
                                    const maxY = Math.max(0, (photoStage.height * clampedS - photoStage.height) * 0.5)
                                    const clampedX = Math.max(-maxX, Math.min(maxX, viewerImage.x))
                                    const clampedY = Math.max(-maxY, Math.min(maxY, viewerImage.y))
                                    photoStage.animateTo(clampedS, clampedX, clampedY)
                                }
                            }
                        }

                        onActiveScaleChanged: {
                            if (!active) return
                            const rawScale = startScale * activeScale
                            const nextS = Math.max(1.0, Math.min(4.0, rawScale))
                            viewerImage.scale = nextS
                            if (nextS <= 1.04) {
                                viewerImage.x = 0
                                viewerImage.y = 0
                            } else {
                                viewerImage.x = startX + translation.x
                                viewerImage.y = startY + translation.y
                                photoStage.clampPan()
                            }
                        }

                        onTranslationChanged: {
                            if (!active || viewerImage.scale <= 1.04) return
                            viewerImage.x = startX + translation.x
                            viewerImage.y = startY + translation.y
                            photoStage.clampPan()
                        }
                    }

                    DragHandler {
                        id: photoPanDrag
                        target: null
                        enabled: !rootWindow.viewerScreenLocked && photoStage.isZoomed && !photoPinch.active
                        property real panOriginX: 0
                        property real panOriginY: 0

                        onActiveChanged: {
                            if (active) {
                                panXAnim.stop()
                                panYAnim.stop()
                                panOriginX = viewerImage.x
                                panOriginY = viewerImage.y
                            } else {
                                photoStage.clampPan()
                            }
                        }

                        onTranslationChanged: {
                            if (active) {
                                viewerImage.x = panOriginX + translation.x
                                viewerImage.y = panOriginY + translation.y
                                photoStage.clampPan()
                            }
                        }
                    }

                    WheelHandler {
                        enabled: !rootWindow.viewerScreenLocked
                        onWheel: function(event) {
                            const factor = event.angleDelta.y > 0 ? 1.18 : 0.84
                            const nextS = viewerImage.scale * factor
                            if (nextS <= 1.04) {
                                photoStage.resetPhotoTransform()
                            } else {
                                const clampedS = Math.max(1.0, Math.min(4.0, nextS))
                                scaleAnim.stop()
                                viewerImage.scale = clampedS
                                photoStage.clampPan()
                            }
                        }
                    }

                    TapHandler {
                        enabled: !rootWindow.viewerScreenLocked
                        onSingleTapped: rootWindow.toggleHud()
                        onDoubleTapped: function(eventPoint) {
                            if (photoStage.isZoomed) {
                                photoStage.resetPhotoTransform()
                            } else {
                                const targetS = 2.2
                                const cx = photoStage.width * 0.5
                                const cy = photoStage.height * 0.5
                                const rawX = (cx - eventPoint.position.x) * (targetS - 1.0)
                                const rawY = (cy - eventPoint.position.y) * (targetS - 1.0)
                                const maxX = Math.max(0, (photoStage.width * targetS - photoStage.width) * 0.5)
                                const maxY = Math.max(0, (photoStage.height * targetS - photoStage.height) * 0.5)
                                const targetX = Math.max(-maxX, Math.min(maxX, rawX))
                                const targetY = Math.max(-maxY, Math.min(maxY, rawY))
                                photoStage.animateTo(targetS, targetX, targetY)
                            }
                        }
                    }
                }

                Loader {
                    id: videoLoader
                    anchors.fill: parent
                    active: rootWindow.viewerOpen && rootWindow.viewerIsVideo

                    sourceComponent: Item {
                        id: videoStage
                        property alias player: mediaPlayer
                        property alias audioOut: playerAudioOut
                        property bool fastForwardHeld: false
                        readonly property string currentSource: {
                            if (!rootWindow.viewerPost || !rootWindow.viewerIsVideo) return ""
                            const rawUrl = rootWindow.viewerPost.fileUrl || ""
                            return rootWindow.mediaSourceForUrl(rawUrl)
                        }
                        readonly property bool autoplayEnabled: Boolean(
                            rootWindow.readProp("settingsManager", "fullscreenAutoplay", true)
                        )
                        readonly property int seekStepMs: rootWindow.seekStepSec * 1000
                        property string pendingAutoplaySource: ""

                        function setFastForward(activeHold) {
                            if (activeHold) {
                                if (rootWindow.viewerScreenLocked) return
                                videoStage.fastForwardHeld = true
                                mediaPlayer.playbackRate = 2.0
                                if (mediaPlayer.playbackState !== MediaPlayer.PlayingState) {
                                    mediaPlayer.play()
                                }
                            } else {
                                videoStage.fastForwardHeld = false
                                mediaPlayer.playbackRate = 1.0
                            }
                        }

                        function releaseFastForward() {
                            setFastForward(false)
                        }

                        function startIfAutoplayAllowed() {
                            if (!rootWindow.viewerOpen || !rootWindow.viewerIsVideo || !rootWindow.authUnlocked) return
                            if (!videoStage.autoplayEnabled) return
                            if (currentSource.length === 0) return
                            if (mediaPlayer.playbackState !== MediaPlayer.PlayingState) {
                                mediaPlayer.play()
                            }
                        }

                        onCurrentSourceChanged: {
                            releaseFastForward()
                            autoplayRetryTimer.stop()
                            mediaPlayer.stop()
                            seekSlider.value = 0
                            pendingAutoplaySource = currentSource
                            if (currentSource.length > 0 && videoStage.autoplayEnabled) {
                                autoplayRetryTimer.restart()
                            }
                        }

                        Timer {
                            id: autoplayRetryTimer
                            interval: 90
                            repeat: false
                            onTriggered: {
                                if (videoStage.pendingAutoplaySource === videoStage.currentSource
                                        && videoStage.currentSource.length > 0) {
                                    videoStage.startIfAutoplayAllowed()
                                }
                            }
                        }

                        MediaPlayer {
                            id: mediaPlayer
                            source: videoStage.currentSource
                            playbackRate: videoStage.fastForwardHeld ? 2.0 : 1.0
                            loops: Boolean(rootWindow.readProp("settingsManager", "loopVideos", true))
                                   ? MediaPlayer.Infinite
                                   : 1

                            onMediaStatusChanged: {
                                if ((mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia)
                                        && videoStage.autoplayEnabled
                                        && videoStage.pendingAutoplaySource === videoStage.currentSource
                                        && rootWindow.viewerOpen
                                        && rootWindow.viewerIsVideo
                                        && rootWindow.authUnlocked) {
                                    autoplayRetryTimer.stop()
                                    videoStage.startIfAutoplayAllowed()
                                }
                            }

                            audioOutput: AudioOutput {
                                id: playerAudioOut
                                muted: Boolean(rootWindow.readProp("settingsManager", "startMuted", false))
                                volume: rootWindow.currentVolumePercent / 100.0
                            }

                            videoOutput: videoOutputItem

                            Component.onDestruction: {
                                releaseFastForward()
                                autoplayRetryTimer.stop()
                                stop()
                                source = ""
                            }
                        }

                        VideoOutput {
                            id: videoOutputItem
                            anchors.fill: parent
                            fillMode: VideoOutput.PreserveAspectFit
                        }

                        VideoSeekOverlay {
                            id: videoSeekOverlay
                            anchors.fill: parent
                            enabled: !rootWindow.viewerScreenLocked
                            seekStepMs: videoStage.seekStepMs
                            currentPositionMs: mediaPlayer.position
                            durationMs: mediaPlayer.duration
                            canSeek: mediaPlayer.seekable
                            onSingleTapRequested: rootWindow.toggleHud()
                            onSeekRequested: function(newPosMs) {
                                mediaPlayer.setPosition(newPosMs)
                            }
                            onSpeedHoldChanged: function(holding) {
                                videoStage.setFastForward(Boolean(holding))
                            }
                        }

                        TimelineScrubPreview {
                            id: scrubPreview
                            z: 30
                            videoSource: videoStage.currentSource
                            active: !rootWindow.viewerScreenLocked && seekSlider.pressed
                            previewPositionMs: Math.round(seekSlider.value)
                            handleX: seekSlider.x + seekSlider.leftPadding
                                     + seekSlider.visualPosition * Math.max(0, seekSlider.availableWidth - 22) + 11
                            y: bottomHud.y - height - 10
                            surfaceCol: rootWindow.surfaceCol
                            textCol: "#FFFFFF"
                        }
                    }
                }
            }

            // 2x speed pill badge at top-center while holding video
            Rectangle {
                id: speedBadge
                z: 65
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: (rootWindow.hudVisible ? 78 : 18) + appRoot.safeTop
                height: 36
                width: speedBadgeRow.implicitWidth + 22
                radius: 18
                color: "#D90F1115"
                border.width: 1
                border.color: rootWindow.accentCol
                visible: rootWindow.viewerOpen && rootWindow.viewerIsVideo && rootWindow.fastForwardActive && !rootWindow.viewerScreenLocked
                opacity: visible ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: 120; easing.type: rootWindow.easingOut } }

                RowLayout {
                    id: speedBadgeRow
                    anchors.centerIn: parent
                    spacing: 6

                    Label {
                        text: "2x"
                        color: rootWindow.accentCol
                        font.family: rootWindow.fontFam
                        font.pixelSize: rootWindow.uiPx(0.95, 14)
                        font.bold: true
                    }

                    Label {
                        text: ">>"
                        color: "#FFFFFF"
                        font.family: rootWindow.fontFam
                        font.pixelSize: rootWindow.uiPx(0.92, 14)
                        font.bold: true
                    }
                }
            }

            BusyIndicator {
                id: vidBusyIndicator
                anchors.centerIn: parent
                readonly property bool shouldRun: rootWindow.viewerOpen
                                               && rootWindow.vp !== null
                                               && (rootWindow.vp.mediaStatus === MediaPlayer.LoadingMedia
                                                   || rootWindow.vp.mediaStatus === MediaPlayer.BufferingMedia)
                running: shouldRun
                opacity: shouldRun ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: rootWindow.animNormal; easing.type: rootWindow.easingOut } }
            }

            // Navigation swipes in viewer
            DragHandler {
                id: viewerDrag
                target: null
                enabled: rootWindow.viewerOpen
                         && rootWindow.authUnlocked
                         && !rootWindow.viewerScreenLocked
                         && !rootWindow.fastForwardActive
                         && !(seekSlider && seekSlider.pressed)
                         && !photoPinch.active
                         && (rootWindow.viewerIsVideo || !photoStage.isZoomed)
                property real lastDx: 0
                property real lastDy: 0

                onTranslationChanged: {
                    lastDx = translation.x
                    lastDy = translation.y
                }

                onActiveChanged: {
                    if (active) {
                        lastDx = 0
                        lastDy = 0
                        return
                    }
                    const ax = Math.abs(lastDx)
                    const ay = Math.abs(lastDy)
                    if (ax > ay && ax >= 85) {
                        rootWindow.stepViewerPost(lastDx < 0 ? 1 : -1)
                    } else if (ay > ax && lastDy >= 130 && (rootWindow.viewerIsVideo || !photoStage.isZoomed)) {
                        rootWindow.closeViewer()
                    }
                    lastDx = 0
                    lastDy = 0
                }
            }

            // Screen unlock corner button when screen lock is active
            TouchButton {
                id: unlockCornerBtn
                z: 70
                visible: rootWindow.viewerOpen && rootWindow.viewerScreenLocked
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 16 + appRoot.safeTop
                anchors.rightMargin: 16 + appRoot.safeRight
                implicitWidth: 52
                implicitHeight: 52
                radiusSize: 26
                hapticMs: 20
                bg: "#990F1115"
                borderColor: "#4DFFFFFF"
                fg: "#FFFFFF"
                Accessible.name: "Разблокировать экран просмотра"
                contentItem: VectorIcon {
                    anchors.centerIn: parent
                    kind: "unlock"
                    iconColor: "#FFFFFF"
                    width: 22
                    height: 22
                }
                onClicked: rootWindow.setScreenLocked(false)
                onPressAndHold: rootWindow.setScreenLocked(false)
            }

            // Top HUD
            Rectangle {
                id: topHud
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 12 + appRoot.safeTop
                anchors.leftMargin: (rootWindow.isLandscape ? 24 : 12) + appRoot.safeLeft
                anchors.rightMargin: (rootWindow.isLandscape ? 24 : 12) + appRoot.safeRight
                height: 58
                radius: 18
                color: "#BF0F1115"
                border.width: 1
                border.color: "#26FFFFFF"
                visible: !rootWindow.viewerScreenLocked && opacity > 0.01
                opacity: (rootWindow.hudVisible && !rootWindow.viewerScreenLocked) ? 1.0 : 0.0
                transform: Translate {
                    id: topHudTranslate
                    y: (rootWindow.hudVisible && !rootWindow.viewerScreenLocked) ? 0 : -20
                    Behavior on y {
                        NumberAnimation {
                            duration: rootWindow.hudVisible ? rootWindow.animNormal : 160
                            easing.type: rootWindow.easingOut
                        }
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: rootWindow.hudVisible ? rootWindow.animNormal : 160
                        easing.type: rootWindow.easingOut
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 8

                    TouchButton {
                        bold: true
                        radiusSize: 14
                        implicitWidth: 48
                        bg: "#26FFFFFF"
                        fg: "#FFFFFF"
                        Accessible.name: "Закрыть просмотрщик"
                        contentItem: VectorIcon {
                            anchors.centerIn: parent
                            kind: "close"
                            iconColor: "#FFFFFF"
                            width: 18
                            height: 18
                        }
                        onClicked: rootWindow.closeViewer()
                    }

                    Label {
                        text: (rootWindow.viewerFromFavorites ? "♥ " : "")
                              + (rootWindow.viewerPost && rootWindow.viewerPost.id
                                 ? ("#" + rootWindow.viewerPost.id + " • ") : "")
                              + (rootWindow.viewerIndex + 1) + "/" + rootWindow.viewerPosts.length
                        color: "#FFFFFF"
                        font.family: rootWindow.fontFam
                        font.pixelSize: rootWindow.uiPx(1.02, 15)
                        font.bold: true
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }

                    TouchButton {
                        id: screenLockBtn
                        radiusSize: 14
                        implicitWidth: 48
                        bg: rootWindow.viewerScreenLocked ? rootWindow.accentCol : "#26FFFFFF"
                        fg: "#FFFFFF"
                        Accessible.name: "Заблокировать экран от нажатий"
                        contentItem: VectorIcon {
                            anchors.centerIn: parent
                            kind: "lock"
                            iconColor: "#FFFFFF"
                            width: 18
                            height: 18
                        }
                        onClicked: rootWindow.setScreenLocked(true)
                    }

                    TouchButton {
                        text: "Инфо"
                        bold: true
                        radiusSize: 14
                        bg: "#26FFFFFF"
                        fg: "#FFFFFF"
                        onClicked: {
                            if (!rootWindow.viewerPost) return
                            const details = rootWindow.callMethod("textWindow", "buildPostDetailsMap", [rootWindow.viewerPost])
                            infoPopup.dialogTitle = "Информация о посте"
                            infoPopup.dialogBody = (details !== undefined && details !== null && String(details).length > 0)
                                    ? String(details)
                                    : JSON.stringify(rootWindow.viewerPost, null, 2)
                            infoPopup.open()
                        }
                    }
                }
            }

            // Bottom HUD
            Rectangle {
                id: bottomHud
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottomMargin: 12 + appRoot.safeBottom
                anchors.leftMargin: (rootWindow.isLandscape ? 24 : 12) + appRoot.safeLeft
                anchors.rightMargin: (rootWindow.isLandscape ? 24 : 12) + appRoot.safeRight
                height: hudCol.implicitHeight + 16
                radius: 20
                color: "#BF0F1115"
                border.width: 1
                border.color: "#26FFFFFF"
                visible: !rootWindow.viewerScreenLocked && opacity > 0.01
                opacity: (rootWindow.hudVisible && !rootWindow.viewerScreenLocked) ? 1.0 : 0.0
                transform: Translate {
                    id: bottomHudTranslate
                    y: (rootWindow.hudVisible && !rootWindow.viewerScreenLocked) ? 0 : 20
                    Behavior on y {
                        NumberAnimation {
                            duration: rootWindow.hudVisible ? rootWindow.animNormal : 160
                            easing.type: rootWindow.easingOut
                        }
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: rootWindow.hudVisible ? rootWindow.animNormal : 160
                        easing.type: rootWindow.easingOut
                    }
                }

                ColumnLayout {
                    id: hudCol
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        visible: rootWindow.viewerIsVideo

                        Label {
                            text: rootWindow.formatTime(seekSlider.value)
                            color: "#FFFFFF"
                            font.family: rootWindow.fontFam
                            font.pixelSize: rootWindow.uiPx(0.84, 13)
                            Layout.preferredWidth: 46
                            horizontalAlignment: Text.AlignRight
                        }

                        Slider {
                            id: seekSlider
                            Layout.fillWidth: true
                            implicitHeight: rootWindow.touchMin
                            live: true
                            from: 0
                            to: (rootWindow.vp && rootWindow.vp.duration > 0)
                                ? rootWindow.vp.duration : 1
                            value: 0
                            Accessible.role: Accessible.Slider
                            Accessible.name: "Перемотка видео"

                            onPressedChanged: {
                                if (pressed) {
                                    rootWindow.callMethod("animationController", "stopHudTimer", [])
                                } else {
                                    if (rootWindow.vp && isFinite(value)) {
                                        const dur = rootWindow.vp.duration > 0 ? rootWindow.vp.duration : value
                                        const targetMs = Math.max(0, Math.min(dur, Math.round(value)))
                                        rootWindow.vp.setPosition(targetMs)
                                    }
                                    const timeoutMs = Number(rootWindow.readProp("settingsManager", "idleHideTimeoutMs", 4500)) || 4500
                                    rootWindow.callMethod("animationController", "startHudTimer", [timeoutMs])
                                }
                            }

                            background: Rectangle {
                                x: seekSlider.leftPadding
                                y: seekSlider.topPadding + (seekSlider.availableHeight - height) / 2
                                width: seekSlider.availableWidth
                                height: 6
                                radius: 3
                                color: Qt.rgba(1, 1, 1, 0.30)

                                Rectangle {
                                    id: seekFillBar
                                    width: isFinite(seekSlider.visualPosition)
                                           ? Math.max(0, Math.min(parent.width, seekSlider.visualPosition * parent.width))
                                           : 0
                                    height: parent.height
                                    radius: 3
                                    color: rootWindow.accentCol
                                    opacity: seekSlider.pressed ? 0.85 : 1.0
                                }
                            }

                            handle: Rectangle {
                                x: seekSlider.leftPadding
                                   + (isFinite(seekSlider.visualPosition)
                                      ? seekSlider.visualPosition * (seekSlider.availableWidth - width)
                                      : 0)
                                y: seekSlider.topPadding + (seekSlider.availableHeight - height) / 2
                                width: 22
                                height: 22
                                radius: 11
                                color: rootWindow.accentCol
                                border.width: 2
                                border.color: "#FFFFFF"
                                scale: seekSlider.pressed ? 1.3 : 1.0
                                Behavior on scale { NumberAnimation { duration: rootWindow.animFast; easing.type: Easing.OutQuad } }
                            }
                        }

                        Label {
                            text: rootWindow.formatTime(rootWindow.vp ? rootWindow.vp.duration : 0)
                            color: "#FFFFFF"
                            font.family: rootWindow.fontFam
                            font.pixelSize: rootWindow.uiPx(0.84, 13)
                            Layout.preferredWidth: 46
                            horizontalAlignment: Text.AlignLeft
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        readonly property int stepSec: rootWindow.seekStepSec

                        TouchButton {
                            bold: true
                            radiusSize: 14
                            implicitWidth: 48
                            bg: "#26FFFFFF"
                            fg: "#FFFFFF"
                            Accessible.name: "Предыдущий пост"
                            contentItem: VectorIcon {
                                anchors.centerIn: parent
                                kind: "prev"
                                iconColor: "#FFFFFF"
                                width: 18
                                height: 18
                            }
                            onClicked: rootWindow.stepViewerPost(-1)
                        }

                        TouchButton {
                            text: "-" + parent.stepSec + "с"
                            radiusSize: 14
                            bg: "#26FFFFFF"
                            fg: "#FFFFFF"
                            visible: rootWindow.viewerIsVideo
                            onClicked: rootWindow.seekBy(-(parent.stepSec * 1000))
                        }

                        TouchButton {
                            readonly property bool playing: rootWindow.vp && rootWindow.vp.playbackState === MediaPlayer.PlayingState
                            radiusSize: 14
                            implicitWidth: 52
                            bg: rootWindow.accentCol
                            fg: "#FFFFFF"
                            visible: rootWindow.viewerIsVideo
                            contentItem: VectorIcon {
                                anchors.centerIn: parent
                                kind: parent.playing ? "pause" : "play"
                                iconColor: "#FFFFFF"
                                width: 20
                                height: 20
                            }
                            onClicked: {
                                if (!rootWindow.vp) return
                                if (rootWindow.vp.playbackState === MediaPlayer.PlayingState) rootWindow.vp.pause()
                                else rootWindow.vp.play()
                            }
                        }

                        TouchButton {
                            text: "+" + parent.stepSec + "с"
                            radiusSize: 14
                            bg: "#26FFFFFF"
                            fg: "#FFFFFF"
                            visible: rootWindow.viewerIsVideo
                            onClicked: rootWindow.seekBy(parent.stepSec * 1000)
                        }

                        TouchButton {
                            id: muteToggleBtn
                            readonly property bool isMuted: rootWindow.vAudioOut ? Boolean(rootWindow.vAudioOut.muted) : false
                            radiusSize: 14
                            implicitWidth: 48
                            bg: isMuted ? "#E6E11D48" : "#26FFFFFF"
                            fg: "#FFFFFF"
                            visible: rootWindow.viewerIsVideo
                            Accessible.name: isMuted ? "Включить звук" : "Выключить звук"
                            contentItem: VectorIcon {
                                anchors.centerIn: parent
                                kind: muteToggleBtn.isMuted ? "volume_off" : "volume_on"
                                iconColor: "#FFFFFF"
                                width: 20
                                height: 20
                            }
                            onClicked: {
                                if (!rootWindow.vAudioOut) return
                                rootWindow.vAudioOut.muted = !rootWindow.vAudioOut.muted
                            }
                        }

                        Item { Layout.fillWidth: true }

                        TouchButton {
                            readonly property bool isFav:
                                (!rootWindow.guestMode && rootWindow.viewerPost)
                                ? rootWindow.isFavoriteId(rootWindow.viewerPost.id)
                                : false
                            visible: !rootWindow.guestMode
                            radiusSize: 14
                            implicitWidth: 48
                            hapticMs: 15
                            bg: isFav ? "#E11D48" : "#26FFFFFF"
                            fg: "#FFFFFF"
                            Accessible.name: isFav ? "Убрать из избранного" : "Добавить в избранное"
                            contentItem: VectorIcon {
                                anchors.centerIn: parent
                                kind: "heart"
                                iconColor: "#FFFFFF"
                                width: 20
                                height: 20
                            }
                            onClicked: {
                                if (rootWindow.viewerPost) rootWindow.togglePostFavorite(rootWindow.viewerPost)
                            }
                        }

                        TouchButton {
                            bold: true
                            radiusSize: 14
                            implicitWidth: 48
                            bg: "#26FFFFFF"
                            fg: "#FFFFFF"
                            Accessible.name: "Скачать файл"
                            contentItem: VectorIcon {
                                anchors.centerIn: parent
                                kind: "download"
                                iconColor: "#FFFFFF"
                                width: 20
                                height: 20
                            }
                            onClicked: {
                                if (rootWindow.viewerPost) {
                                    rootWindow.callMethod("appController", "saveMediaToDownloads",
                                                          [rootWindow.viewerPost.fileUrl,
                                                           String(rootWindow.viewerPost.id || ""), ""])
                                }
                            }
                        }

                        TouchButton {
                            bold: true
                            radiusSize: 14
                            implicitWidth: 48
                            bg: "#26FFFFFF"
                            fg: "#FFFFFF"
                            Accessible.name: "Следующий пост"
                            contentItem: VectorIcon {
                                anchors.centerIn: parent
                                kind: "next"
                                iconColor: "#FFFFFF"
                                width: 18
                                height: 18
                            }
                            onClicked: rootWindow.stepViewerPost(1)
                        }
                    }
                }
            }

            Connections {
                target: rootWindow.vp
                function onPositionChanged() {
                    if (!seekSlider.pressed && rootWindow.vp) {
                        seekSlider.value = rootWindow.vp.position
                    }
                }
            }
        }

        Connections {
            target: rootWindow
            function onViewerPostChanged() {
                seekSlider.value = 0
                photoStage.resetPhotoTransform()
            }
        }

        // Toast snackbar for path updates
        Popup {
            id: toastSnackbar
            parent: appRoot
            property string message: ""
            x: Math.round((parent.width - width) / 2)
            y: parent.height - height - 86 - appRoot.safeBottom
            width: Math.min(parent.width - 24, 420)
            height: 48
            modal: false
            dim: false
            padding: 10
            closePolicy: Popup.CloseOnEscape

            Timer {
                interval: 2400
                running: toastSnackbar.opened
                onTriggered: toastSnackbar.close()
            }

            background: Rectangle {
                radius: 14
                color: rootWindow.surfaceCol
                border.width: 1
                border.color: rootWindow.accentCol
            }

            Label {
                anchors.centerIn: parent
                width: parent.width - 16
                text: toastSnackbar.message
                color: rootWindow.textCol
                font.family: rootWindow.fontFam
                font.pixelSize: rootWindow.uiPx(0.95, 14)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
        }

        // Undo snackbar for favorites
        Popup {
            id: undoSnackbar
            parent: appRoot
            x: Math.round((parent.width - width) / 2)
            y: parent.height - height - 86 - appRoot.safeBottom
            width: Math.min(parent.width - 24, 420)
            height: 54
            modal: false
            dim: false
            padding: 8
            closePolicy: Popup.CloseOnEscape

            Timer {
                interval: 4000
                running: undoSnackbar.opened
                onTriggered: undoSnackbar.close()
            }

            background: Rectangle {
                id: undoBg
                radius: 16
                color: rootWindow.surfaceCol
                border.width: 1
                border.color: rootWindow.accentCol
                opacity: undoSnackbar.opened ? 1.0 : 0.0
                transform: Translate {
                    id: undoTranslate
                    y: undoSnackbar.opened ? 0 : 80
                    Behavior on y {
                        NumberAnimation {
                            duration: undoSnackbar.opened ? 240 : 180
                            easing.type: rootWindow.easingOut
                        }
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: undoSnackbar.opened ? 240 : 180
                        easing.type: rootWindow.easingOut
                    }
                }
            }

            RowLayout {
                anchors.fill: parent
                spacing: 8

                Label {
                    text: "Удалено из избранного"
                    color: rootWindow.textCol
                    font.family: rootWindow.fontFam
                    font.pixelSize: rootWindow.uiPx(0.95, 14)
                    Layout.fillWidth: true
                }

                TouchButton {
                    text: "Отменить"
                    fontScale: 0.88
                    minPx: 13
                    implicitHeight: 40
                    bg: rootWindow.accentCol
                    fg: "#FFFFFF"
                    bold: true
                    onClicked: rootWindow.undoRemoveFavorite()
                }
            }
        }

        // Back exit hint
        Rectangle {
            id: exitHintRect
            visible: opacity > 0.01
            z: 200
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 88 + appRoot.safeBottom
            radius: 20
            color: "#E60F1115"
            border.width: 1
            border.color: "#33FFFFFF"
            width: exitLabel.implicitWidth + 32
            height: 44
            opacity: rootWindow.exitArmed ? 1.0 : 0.0
            transform: Translate {
                id: exitTranslate
                y: rootWindow.exitArmed ? 0 : 40
                Behavior on y {
                    NumberAnimation {
                        duration: rootWindow.exitArmed ? rootWindow.animNormal : 180
                        easing.type: rootWindow.easingOut
                    }
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: rootWindow.exitArmed ? rootWindow.animNormal : 180
                    easing.type: rootWindow.easingOut
                }
            }

            Label {
                id: exitLabel
                anchors.centerIn: parent
                text: "Нажмите «Назад» ещё раз для выхода"
                color: "#FFFFFF"
                font.family: rootWindow.fontFam
                font.pixelSize: rootWindow.uiPx(0.95, 14)
            }
        }

        InfoDialog {
            id: infoPopup
        }
    }
}