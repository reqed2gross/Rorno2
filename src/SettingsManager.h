#pragma once

#include <QObject>
#include <QSettings>
#include <QString>
#include <QStringList>

class SettingsManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString themeName READ themeName WRITE setThemeName NOTIFY themeNameChanged)
    Q_PROPERTY(bool darkMode READ darkMode WRITE setDarkMode NOTIFY darkModeChanged)
    Q_PROPERTY(bool darkTheme READ darkTheme WRITE setDarkTheme NOTIFY darkThemeChanged)
    Q_PROPERTY(QString fontFamily READ fontFamily WRITE setFontFamily NOTIFY fontFamilyChanged)
    Q_PROPERTY(int fontSizePt READ fontSizePt WRITE setFontSizePt NOTIFY fontSizePtChanged)
    Q_PROPERTY(int pageLimit READ pageLimit WRITE setPageLimit NOTIFY pageLimitChanged)
    Q_PROPERTY(int seekStepSeconds READ seekStepSeconds WRITE setSeekStepSeconds NOTIFY seekStepSecondsChanged)
    Q_PROPERTY(int idleHideTimeoutMs READ idleHideTimeoutMs WRITE setIdleHideTimeoutMs NOTIFY idleHideTimeoutMsChanged)
    Q_PROPERTY(int lastVolumePercent READ lastVolumePercent WRITE setLastVolumePercent NOTIFY lastVolumePercentChanged)

    Q_PROPERTY(bool staggeredMode READ staggeredMode WRITE setStaggeredMode NOTIFY staggeredModeChanged)
    Q_PROPERTY(bool blurFeedPreviews READ blurFeedPreviews WRITE setBlurFeedPreviews NOTIFY blurFeedPreviewsChanged)
    Q_PROPERTY(qreal blurStrength READ blurStrength WRITE setBlurStrength NOTIFY blurStrengthChanged)
    Q_PROPERTY(bool autoLockOnMinimize READ autoLockOnMinimize WRITE setAutoLockOnMinimize NOTIFY autoLockOnMinimizeChanged)
    Q_PROPERTY(bool clearHistoryOnMinimize READ clearHistoryOnMinimize WRITE setClearHistoryOnMinimize NOTIFY clearHistoryOnMinimizeChanged)
    Q_PROPERTY(bool fullscreenAutoplay READ fullscreenAutoplay WRITE setFullscreenAutoplay NOTIFY fullscreenAutoplayChanged)
    Q_PROPERTY(bool loopVideos READ loopVideos WRITE setLoopVideos NOTIFY loopVideosChanged)
    Q_PROPERTY(bool startMuted READ startMuted WRITE setStartMuted NOTIFY startMutedChanged)
    Q_PROPERTY(bool skipWelcomeScreen READ skipWelcomeScreen WRITE setSkipWelcomeScreen NOTIFY skipWelcomeScreenChanged)
    Q_PROPERTY(bool saveFavoritesLocalMedia READ saveFavoritesLocalMedia WRITE setSaveFavoritesLocalMedia NOTIFY saveFavoritesLocalMediaChanged)
    Q_PROPERTY(bool instantSaveWithoutDialog READ instantSaveWithoutDialog WRITE setInstantSaveWithoutDialog NOTIFY instantSaveWithoutDialogChanged)
    Q_PROPERTY(bool autoPauseOnMinimize READ autoPauseOnMinimize WRITE setAutoPauseOnMinimize NOTIFY autoPauseOnMinimizeChanged)
    Q_PROPERTY(bool startInSearchMode READ startInSearchMode WRITE setStartInSearchMode NOTIFY startInSearchModeChanged)
    Q_PROPERTY(bool hideStatusLabel READ hideStatusLabel WRITE setHideStatusLabel NOTIFY hideStatusLabelChanged)
    Q_PROPERTY(bool hideBlacklistPanel READ hideBlacklistPanel WRITE setHideBlacklistPanel NOTIFY hideBlacklistPanelChanged)
    Q_PROPERTY(bool hideCredsPanel READ hideCredsPanel WRITE setHideCredsPanel NOTIFY hideCredsPanelChanged)

    Q_PROPERTY(QString downloadDir READ downloadDir WRITE setDownloadDir NOTIFY downloadDirChanged)
    Q_PROPERTY(QString favoritesMediaDir READ favoritesMediaDir WRITE setFavoritesMediaDir NOTIFY favoritesMediaDirChanged)
    Q_PROPERTY(QString blacklistRaw READ blacklistRaw WRITE setBlacklistRaw NOTIFY blacklistRawChanged)
    Q_PROPERTY(QString appPinCode READ appPinCode WRITE setAppPinCode NOTIFY appPinCodeChanged)
    Q_PROPERTY(QString guestPinCode READ guestPinCode WRITE setGuestPinCode NOTIFY guestPinCodeChanged)
    Q_PROPERTY(QString savedFavoritesJson READ savedFavoritesJson WRITE setSavedFavoritesJson NOTIFY savedFavoritesJsonChanged)
    Q_PROPERTY(QString savedFavoritePostsJson READ savedFavoritePostsJson WRITE setSavedFavoritePostsJson NOTIFY savedFavoritePostsJsonChanged)
    Q_PROPERTY(QStringList searchHistory READ searchHistory WRITE setSearchHistory NOTIFY searchHistoryChanged)

public:
    explicit SettingsManager(QObject *parent = nullptr);
    SettingsManager(const QString &appDataDir,
                    const QString &downloadsDir,
                    const QString &cacheDir,
                    QObject *parent = nullptr);

    QString themeName() const;
    void setThemeName(const QString &value);

    bool darkMode() const;
    void setDarkMode(bool value);

    bool darkTheme() const;
    void setDarkTheme(bool value);

    QString fontFamily() const;
    void setFontFamily(const QString &value);

    int fontSizePt() const;
    void setFontSizePt(int value);

    int pageLimit() const;
    void setPageLimit(int value);

    int seekStepSeconds() const;
    void setSeekStepSeconds(int value);

    int idleHideTimeoutMs() const;
    void setIdleHideTimeoutMs(int value);

    int lastVolumePercent() const;
    void setLastVolumePercent(int value);

    bool staggeredMode() const;
    void setStaggeredMode(bool value);

    bool blurFeedPreviews() const;
    void setBlurFeedPreviews(bool value);

    qreal blurStrength() const;
    void setBlurStrength(qreal value);

    bool autoLockOnMinimize() const;
    void setAutoLockOnMinimize(bool value);

    bool clearHistoryOnMinimize() const;
    void setClearHistoryOnMinimize(bool value);

    bool fullscreenAutoplay() const;
    void setFullscreenAutoplay(bool value);

    bool loopVideos() const;
    void setLoopVideos(bool value);

    bool startMuted() const;
    void setStartMuted(bool value);

    bool skipWelcomeScreen() const;
    void setSkipWelcomeScreen(bool value);

    bool saveFavoritesLocalMedia() const;
    void setSaveFavoritesLocalMedia(bool value);

    bool instantSaveWithoutDialog() const;
    void setInstantSaveWithoutDialog(bool value);

    bool autoPauseOnMinimize() const;
    void setAutoPauseOnMinimize(bool value);

    bool startInSearchMode() const;
    void setStartInSearchMode(bool value);

    bool hideStatusLabel() const;
    void setHideStatusLabel(bool value);

    bool hideBlacklistPanel() const;
    void setHideBlacklistPanel(bool value);

    bool hideCredsPanel() const;
    void setHideCredsPanel(bool value);

    QString downloadDir() const;
    void setDownloadDir(const QString &value);

    QString favoritesMediaDir() const;
    void setFavoritesMediaDir(const QString &value);

    QString blacklistRaw() const;
    void setBlacklistRaw(const QString &value);

    QString appPinCode() const;
    void setAppPinCode(const QString &value);

    QString guestPinCode() const;
    void setGuestPinCode(const QString &value);

    QString savedFavoritesJson() const;
    void setSavedFavoritesJson(const QString &value);

    QString savedFavoritePostsJson() const;
    void setSavedFavoritePostsJson(const QString &value);

    QStringList searchHistory() const;
    void setSearchHistory(const QStringList &value);

    Q_INVOKABLE void addSearchHistory(const QString &query);
    Q_INVOKABLE void setThemeAndDark(const QString &theme, bool dark);
    Q_INVOKABLE void clearSearchHistory();
    Q_INVOKABLE void clearMediaCacheFiles();
    Q_INVOKABLE bool exportFavoritesToJsonFile(const QString &filePath) const;
    Q_INVOKABLE bool importFavoritesFromJsonFile(const QString &filePath);
    Q_INVOKABLE void sync();

signals:
    void settingsChanged();
    void themeNameChanged();
    void darkModeChanged();
    void darkThemeChanged();
    void fontFamilyChanged();
    void fontSizePtChanged();
    void pageLimitChanged();
    void seekStepSecondsChanged();
    void idleHideTimeoutMsChanged();
    void lastVolumePercentChanged();
    void staggeredModeChanged();
    void blurFeedPreviewsChanged();
    void blurStrengthChanged();
    void autoLockOnMinimizeChanged();
    void clearHistoryOnMinimizeChanged();
    void fullscreenAutoplayChanged();
    void loopVideosChanged();
    void startMutedChanged();
    void skipWelcomeScreenChanged();
    void saveFavoritesLocalMediaChanged();
    void instantSaveWithoutDialogChanged();
    void autoPauseOnMinimizeChanged();
    void startInSearchModeChanged();
    void hideStatusLabelChanged();
    void hideBlacklistPanelChanged();
    void hideCredsPanelChanged();
    void downloadDirChanged();
    void favoritesMediaDirChanged();
    void blacklistRawChanged();
    void appPinCodeChanged();
    void guestPinCodeChanged();
    void savedFavoritesJsonChanged();
    void savedFavoritePostsJsonChanged();
    void searchHistoryChanged();

private:
    QString normalizeFourDigitPin(const QString &raw, bool allowEmpty) const;
    mutable QSettings m_settings;
    QString m_fallbackAppDataDir;
    QString m_fallbackDownloadsDir;
    QString m_fallbackCacheDir;
};