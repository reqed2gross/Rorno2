#include "SettingsManager.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QtMath>

namespace {
QString defaultDownloadsPath(const QString &overrideDir, const QString &fallbackAppData)
{
    if (!overrideDir.trimmed().isEmpty()) {
        return QDir(overrideDir.trimmed()).filePath(QStringLiteral("Rorno"));
    }
    const QString dl = QStandardPaths::writableLocation(QStandardPaths::DownloadLocation);
    if (!dl.isEmpty()) {
        return QDir(dl).filePath(QStringLiteral("Rorno"));
    }
    const QString appData = fallbackAppData.trimmed().isEmpty()
                                ? QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
                                : fallbackAppData.trimmed();
    return QDir(appData).filePath(QStringLiteral("Downloads"));
}

QString defaultFavoritesMediaPath(const QString &fallbackAppData)
{
    const QString appData = fallbackAppData.trimmed().isEmpty()
    ? QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
    : fallbackAppData.trimmed();
    return QDir(appData).filePath(QStringLiteral("FavoritesMedia"));
}

QString defaultCachePath(const QString &overrideCacheDir, const QString &fallbackAppData)
{
    if (!overrideCacheDir.trimmed().isEmpty()) {
        return QDir(overrideCacheDir.trimmed()).filePath(QStringLiteral("media"));
    }
    const QString cacheDir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    if (!cacheDir.isEmpty()) {
        return QDir(cacheDir).filePath(QStringLiteral("media"));
    }
    const QString appData = fallbackAppData.trimmed().isEmpty()
                                ? QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
                                : fallbackAppData.trimmed();
    return QDir(appData).filePath(QStringLiteral("cache/media"));
}
} // namespace

SettingsManager::SettingsManager(QObject *parent)
    : QObject(parent)
    , m_settings(QStringLiteral("Rorno"), QStringLiteral("Rule34App"))
{
}

SettingsManager::SettingsManager(const QString &appDataDir,
                                 const QString &downloadsDir,
                                 const QString &cacheDir,
                                 QObject *parent)
    : QObject(parent)
    , m_settings(QStringLiteral("Rorno"), QStringLiteral("Rule34App"))
    , m_fallbackAppDataDir(appDataDir)
    , m_fallbackDownloadsDir(downloadsDir)
    , m_fallbackCacheDir(cacheDir)
{
}

QString SettingsManager::normalizeFourDigitPin(const QString &raw, bool allowEmpty) const
{
    const QString trimmed = raw.trimmed();
    if (allowEmpty && trimmed.isEmpty()) {
        return QString();
    }
    static const QRegularExpression re(QStringLiteral("^\\d{4}$"));
    return re.match(trimmed).hasMatch() ? trimmed : QString();
}

QString SettingsManager::themeName() const
{
    return m_settings.value(QStringLiteral("ui/themeName"), QStringLiteral("Midnight")).toString();
}

void SettingsManager::setThemeName(const QString &value)
{
    const QString v = value.trimmed().isEmpty() ? QStringLiteral("Midnight") : value.trimmed();
    if (themeName() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/themeName"), v);
    emit themeNameChanged();
    emit settingsChanged();
}

bool SettingsManager::darkMode() const
{
    return m_settings.value(QStringLiteral("ui/darkMode"), true).toBool();
}

void SettingsManager::setDarkMode(bool value)
{
    if (darkMode() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/darkMode"), value);
    emit darkModeChanged();
    emit darkThemeChanged();
    emit settingsChanged();
}

bool SettingsManager::darkTheme() const
{
    return darkMode();
}

void SettingsManager::setDarkTheme(bool value)
{
    setDarkMode(value);
}

QString SettingsManager::fontFamily() const
{
    return m_settings.value(QStringLiteral("ui/fontFamily"), QStringLiteral("Segoe UI")).toString();
}

void SettingsManager::setFontFamily(const QString &value)
{
    const QString v = value.trimmed();
    if (fontFamily() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/fontFamily"), v);
    emit fontFamilyChanged();
    emit settingsChanged();
}

int SettingsManager::fontSizePt() const
{
    const int val = m_settings.value(QStringLiteral("ui/fontSizePt"), 13).toInt();
    return qBound(10, val, 24);
}

void SettingsManager::setFontSizePt(int value)
{
    const int v = qBound(10, value, 24);
    if (fontSizePt() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/fontSizePt"), v);
    emit fontSizePtChanged();
    emit settingsChanged();
}

int SettingsManager::pageLimit() const
{
    const int val = m_settings.value(QStringLiteral("feed/pageLimit"), 40).toInt();
    return qBound(10, val, 100);
}

void SettingsManager::setPageLimit(int value)
{
    const int v = qBound(10, value, 100);
    if (pageLimit() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("feed/pageLimit"), v);
    emit pageLimitChanged();
    emit settingsChanged();
}

int SettingsManager::seekStepSeconds() const
{
    const int val = m_settings.value(QStringLiteral("player/seekStepSeconds"), 5).toInt();
    return (val == 5 || val == 10 || val == 15) ? val : 5;
}

void SettingsManager::setSeekStepSeconds(int value)
{
    const int v = (value == 5 || value == 10 || value == 15) ? value : 5;
    if (seekStepSeconds() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("player/seekStepSeconds"), v);
    emit seekStepSecondsChanged();
    emit settingsChanged();
}

int SettingsManager::idleHideTimeoutMs() const
{
    const int val = m_settings.value(QStringLiteral("player/idleHideTimeoutMs"), 4500).toInt();
    return qBound(1000, val, 15000);
}

void SettingsManager::setIdleHideTimeoutMs(int value)
{
    const int v = qBound(1000, value, 15000);
    if (idleHideTimeoutMs() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("player/idleHideTimeoutMs"), v);
    emit idleHideTimeoutMsChanged();
    emit settingsChanged();
}

int SettingsManager::lastVolumePercent() const
{
    const int val = m_settings.value(QStringLiteral("player/lastVolumePercent"), 80).toInt();
    return qBound(0, val, 100);
}

void SettingsManager::setLastVolumePercent(int value)
{
    const int v = qBound(0, value, 100);
    if (lastVolumePercent() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("player/lastVolumePercent"), v);
    emit lastVolumePercentChanged();
    emit settingsChanged();
}

bool SettingsManager::staggeredMode() const
{
    return m_settings.value(QStringLiteral("feed/staggeredMode"), false).toBool();
}

void SettingsManager::setStaggeredMode(bool value)
{
    if (staggeredMode() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("feed/staggeredMode"), value);
    emit staggeredModeChanged();
    emit settingsChanged();
}

bool SettingsManager::blurFeedPreviews() const
{
    return m_settings.value(QStringLiteral("privacy/blurFeedPreviews"), false).toBool();
}

void SettingsManager::setBlurFeedPreviews(bool value)
{
    if (blurFeedPreviews() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("privacy/blurFeedPreviews"), value);
    emit blurFeedPreviewsChanged();
    emit settingsChanged();
}

qreal SettingsManager::blurStrength() const
{
    bool ok = false;
    const qreal raw = m_settings.value(QStringLiteral("privacy/blurStrength"), 1.0).toReal(&ok);
    if (!ok || !qIsFinite(raw)) {
        return 1.0;
    }
    const qreal norm = raw > 1.0 ? (raw / 100.0) : raw;
    return qBound<qreal>(0.10, norm, 1.00);
}

void SettingsManager::setBlurStrength(qreal value)
{
    if (!qIsFinite(value)) {
        return;
    }
    const qreal norm = value > 1.0 ? (value / 100.0) : value;
    const qreal v = qBound<qreal>(0.10, norm, 1.00);
    if (qFuzzyCompare(blurStrength(), v)) {
        return;
    }
    m_settings.setValue(QStringLiteral("privacy/blurStrength"), v);
    emit blurStrengthChanged();
    emit settingsChanged();
}

bool SettingsManager::autoLockOnMinimize() const
{
    return m_settings.value(QStringLiteral("privacy/autoLockOnMinimize"), false).toBool();
}

void SettingsManager::setAutoLockOnMinimize(bool value)
{
    if (autoLockOnMinimize() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("privacy/autoLockOnMinimize"), value);
    emit autoLockOnMinimizeChanged();
    emit settingsChanged();
}

bool SettingsManager::clearHistoryOnMinimize() const
{
    return m_settings.value(QStringLiteral("privacy/clearHistoryOnMinimize"), false).toBool();
}

void SettingsManager::setClearHistoryOnMinimize(bool value)
{
    if (clearHistoryOnMinimize() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("privacy/clearHistoryOnMinimize"), value);
    emit clearHistoryOnMinimizeChanged();
    emit settingsChanged();
}

bool SettingsManager::fullscreenAutoplay() const
{
    return m_settings.value(QStringLiteral("player/fullscreenAutoplay"), true).toBool();
}

void SettingsManager::setFullscreenAutoplay(bool value)
{
    if (fullscreenAutoplay() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("player/fullscreenAutoplay"), value);
    emit fullscreenAutoplayChanged();
    emit settingsChanged();
}

bool SettingsManager::loopVideos() const
{
    return m_settings.value(QStringLiteral("player/loopVideos"), true).toBool();
}

void SettingsManager::setLoopVideos(bool value)
{
    if (loopVideos() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("player/loopVideos"), value);
    emit loopVideosChanged();
    emit settingsChanged();
}

bool SettingsManager::startMuted() const
{
    return m_settings.value(QStringLiteral("player/startMuted"), false).toBool();
}

void SettingsManager::setStartMuted(bool value)
{
    if (startMuted() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("player/startMuted"), value);
    emit startMutedChanged();
    emit settingsChanged();
}

bool SettingsManager::skipWelcomeScreen() const
{
    return m_settings.value(QStringLiteral("ui/skipWelcomeScreen"), false).toBool();
}

void SettingsManager::setSkipWelcomeScreen(bool value)
{
    if (skipWelcomeScreen() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/skipWelcomeScreen"), value);
    emit skipWelcomeScreenChanged();
    emit settingsChanged();
}

bool SettingsManager::saveFavoritesLocalMedia() const
{
    return m_settings.value(QStringLiteral("favorites/saveLocalMedia"), false).toBool();
}

void SettingsManager::setSaveFavoritesLocalMedia(bool value)
{
    if (saveFavoritesLocalMedia() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("favorites/saveLocalMedia"), value);
    emit saveFavoritesLocalMediaChanged();
    emit settingsChanged();
}

bool SettingsManager::instantSaveWithoutDialog() const
{
    return m_settings.value(QStringLiteral("downloads/instantSaveWithoutDialog"), false).toBool();
}

void SettingsManager::setInstantSaveWithoutDialog(bool value)
{
    if (instantSaveWithoutDialog() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("downloads/instantSaveWithoutDialog"), value);
    emit instantSaveWithoutDialogChanged();
    emit settingsChanged();
}

bool SettingsManager::autoPauseOnMinimize() const
{
    return m_settings.value(QStringLiteral("player/autoPauseOnMinimize"), true).toBool();
}

void SettingsManager::setAutoPauseOnMinimize(bool value)
{
    if (autoPauseOnMinimize() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("player/autoPauseOnMinimize"), value);
    emit autoPauseOnMinimizeChanged();
    emit settingsChanged();
}

bool SettingsManager::startInSearchMode() const
{
    return m_settings.value(QStringLiteral("ui/startInSearchMode"), false).toBool();
}

void SettingsManager::setStartInSearchMode(bool value)
{
    if (startInSearchMode() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/startInSearchMode"), value);
    emit startInSearchModeChanged();
    emit settingsChanged();
}

bool SettingsManager::hideStatusLabel() const
{
    return m_settings.value(QStringLiteral("ui/hideStatusLabel"), false).toBool();
}

void SettingsManager::setHideStatusLabel(bool value)
{
    if (hideStatusLabel() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/hideStatusLabel"), value);
    emit hideStatusLabelChanged();
    emit settingsChanged();
}

bool SettingsManager::hideBlacklistPanel() const
{
    return m_settings.value(QStringLiteral("ui/hideBlacklistPanel"), false).toBool();
}

void SettingsManager::setHideBlacklistPanel(bool value)
{
    if (hideBlacklistPanel() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/hideBlacklistPanel"), value);
    emit hideBlacklistPanelChanged();
    emit settingsChanged();
}

bool SettingsManager::hideCredsPanel() const
{
    return m_settings.value(QStringLiteral("ui/hideCredsPanel"), false).toBool();
}

void SettingsManager::setHideCredsPanel(bool value)
{
    if (hideCredsPanel() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("ui/hideCredsPanel"), value);
    emit hideCredsPanelChanged();
    emit settingsChanged();
}

QString SettingsManager::downloadDir() const
{
    const QString v = m_settings.value(QStringLiteral("paths/downloadDir")).toString().trimmed();
    return v.isEmpty() ? defaultDownloadsPath(m_fallbackDownloadsDir, m_fallbackAppDataDir) : v;
}

void SettingsManager::setDownloadDir(const QString &value)
{
    const QString v = value.trimmed().isEmpty()
    ? defaultDownloadsPath(m_fallbackDownloadsDir, m_fallbackAppDataDir)
    : value.trimmed();
    if (downloadDir() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("paths/downloadDir"), v);
    emit downloadDirChanged();
    emit settingsChanged();
}

QString SettingsManager::favoritesMediaDir() const
{
    const QString v = m_settings.value(QStringLiteral("paths/favoritesMediaDir")).toString().trimmed();
    return v.isEmpty() ? defaultFavoritesMediaPath(m_fallbackAppDataDir) : v;
}

void SettingsManager::setFavoritesMediaDir(const QString &value)
{
    const QString v = value.trimmed().isEmpty()
    ? defaultFavoritesMediaPath(m_fallbackAppDataDir)
    : value.trimmed();
    if (favoritesMediaDir() == v) {
        return;
    }
    m_settings.setValue(QStringLiteral("paths/favoritesMediaDir"), v);
    emit favoritesMediaDirChanged();
    emit settingsChanged();
}

QString SettingsManager::blacklistRaw() const
{
    return m_settings.value(QStringLiteral("search/blacklistRaw")).toString();
}

void SettingsManager::setBlacklistRaw(const QString &value)
{
    if (blacklistRaw() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("search/blacklistRaw"), value);
    emit blacklistRawChanged();
    emit settingsChanged();
}

QString SettingsManager::appPinCode() const
{
    const QString raw = m_settings.value(QStringLiteral("security/appPinCode")).toString();
    const QString norm = normalizeFourDigitPin(raw, false);
    return norm.isEmpty() ? QStringLiteral("5253") : norm;
}

void SettingsManager::setAppPinCode(const QString &value)
{
    const QString norm = normalizeFourDigitPin(value, false);
    if (norm.isEmpty() || appPinCode() == norm) {
        return;
    }
    m_settings.setValue(QStringLiteral("security/appPinCode"), norm);
    emit appPinCodeChanged();
    emit settingsChanged();
}

QString SettingsManager::guestPinCode() const
{
    const QString raw = m_settings.value(QStringLiteral("security/guestPinCode")).toString();
    return normalizeFourDigitPin(raw, true);
}

void SettingsManager::setGuestPinCode(const QString &value)
{
    const QString norm = normalizeFourDigitPin(value, true);
    if (guestPinCode() == norm && !(!value.trimmed().isEmpty() && norm.isEmpty())) {
        return;
    }
    if (!value.trimmed().isEmpty() && norm.isEmpty()) {
        return;
    }
    m_settings.setValue(QStringLiteral("security/guestPinCode"), norm);
    emit guestPinCodeChanged();
    emit settingsChanged();
}

QString SettingsManager::savedFavoritesJson() const
{
    return m_settings.value(QStringLiteral("favorites/savedIdsJson")).toString();
}

void SettingsManager::setSavedFavoritesJson(const QString &value)
{
    if (savedFavoritesJson() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("favorites/savedIdsJson"), value);
    emit savedFavoritesJsonChanged();
}

QString SettingsManager::savedFavoritePostsJson() const
{
    return m_settings.value(QStringLiteral("favorites/savedPostsJson")).toString();
}

void SettingsManager::setSavedFavoritePostsJson(const QString &value)
{
    if (savedFavoritePostsJson() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("favorites/savedPostsJson"), value);
    emit savedFavoritePostsJsonChanged();
}

QStringList SettingsManager::searchHistory() const
{
    return m_settings.value(QStringLiteral("search/history")).toStringList();
}

void SettingsManager::setSearchHistory(const QStringList &value)
{
    if (searchHistory() == value) {
        return;
    }
    m_settings.setValue(QStringLiteral("search/history"), value);
    emit searchHistoryChanged();
}

void SettingsManager::addSearchHistory(const QString &query)
{
    const QString clean = query.trimmed();
    if (clean.isEmpty()) {
        return;
    }
    QStringList list = searchHistory();
    list.removeAll(clean);
    list.prepend(clean);
    while (list.size() > 25) {
        list.removeLast();
    }
    setSearchHistory(list);
}

void SettingsManager::setThemeAndDark(const QString &theme, bool dark)
{
    setThemeName(theme);
    setDarkMode(dark);
    m_settings.sync();
}

void SettingsManager::clearSearchHistory()
{
    m_settings.remove(QStringLiteral("search/history"));
    m_settings.sync();
    emit searchHistoryChanged();
}

void SettingsManager::clearMediaCacheFiles()
{
    QDir cacheDir(defaultCachePath(m_fallbackCacheDir, m_fallbackAppDataDir));
    if (cacheDir.exists()) {
        cacheDir.removeRecursively();
        cacheDir.mkpath(QStringLiteral("."));
    }
}

bool SettingsManager::exportFavoritesToJsonFile(const QString &filePath) const
{
    if (filePath.trimmed().isEmpty()) {
        return false;
    }
    QJsonObject root;
    root.insert(QStringLiteral("favorites"), savedFavoritesJson());
    root.insert(QStringLiteral("favoritePosts"), savedFavoritePostsJson());

    QFile outFile(filePath);
    if (!outFile.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        return false;
    }
    const QJsonDocument doc(root);
    outFile.write(doc.toJson(QJsonDocument::Indented));
    outFile.close();
    return true;
}

bool SettingsManager::importFavoritesFromJsonFile(const QString &filePath)
{
    if (filePath.trimmed().isEmpty()) {
        return false;
    }
    QFile inFile(filePath);
    if (!inFile.open(QIODevice::ReadOnly)) {
        return false;
    }
    QJsonParseError parseErr{};
    const QJsonDocument doc = QJsonDocument::fromJson(inFile.readAll(), &parseErr);
    inFile.close();
    if (parseErr.error != QJsonParseError::NoError || !doc.isObject()) {
        return false;
    }
    const QJsonObject root = doc.object();
    if (root.contains(QStringLiteral("favorites")) && root.value(QStringLiteral("favorites")).isString()) {
        setSavedFavoritesJson(root.value(QStringLiteral("favorites")).toString());
    }
    if (root.contains(QStringLiteral("favoritePosts")) && root.value(QStringLiteral("favoritePosts")).isString()) {
        setSavedFavoritePostsJson(root.value(QStringLiteral("favoritePosts")).toString());
    }
    m_settings.sync();
    return true;
}

void SettingsManager::sync()
{
    m_settings.sync();
}