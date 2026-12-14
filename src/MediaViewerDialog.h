#pragma once

#include "Rule34Client.h"

#include <QAudioOutput>
#include <QDialog>
#include <QLabel>
#include <QMediaPlayer>
#include <QPushButton>
#include <QSlider>
#include <QVideoWidget>
#include <QWidget>

class MediaViewerDialog : public QDialog
{
    Q_OBJECT

public:
    explicit MediaViewerDialog(const PostItem& post,
                               bool isFavorite,
                               bool loopVideo = true,
                               bool startMuted = false,
                               int volumePercent = 80,
                               int seekStepSeconds = 5,
                               const QString& downloadDir = QString(),
                               QWidget* parent = nullptr);
    ~MediaViewerDialog() override;

signals:
    void favoriteToggled(const QString& postId, bool nowFavorite);
    void volumeChanged(int volumePercent);
    void mediaSaved(const QString& savedPath);

private slots:
    void onTogglePlayClicked();
    void onSeekBackClicked();
    void onSeekForwardClicked();
    void onVolumeDownClicked();
    void onVolumeUpClicked();
    void onToggleMuteClicked();
    void onSaveMediaClicked();
    void onToggleFavoriteClicked();
    void onToggleFullScreenClicked();
    void onPositionChanged(qint64 positionMs);
    void onDurationChanged(qint64 durationMs);

private:
    void setupUi();
    void updateFavoriteButton();
    void updatePlayButton();
    void updateMuteButton();
    void updateVolumeLabel();
    static QString formatTime(qint64 ms);

    PostItem m_post;
    bool m_isFavorite = false;
    bool m_loopVideo = true;
    bool m_startMuted = false;
    int m_volumePercent = 80;
    int m_seekStepSeconds = 5;
    QString m_downloadDir;

    QLabel* m_statusLabel = nullptr;
    QLabel* m_imageLabel = nullptr;
    QVideoWidget* m_videoWidget = nullptr;
    QMediaPlayer* m_player = nullptr;
    QAudioOutput* m_audioOutput = nullptr;

    QWidget* m_videoControlsPanel = nullptr;
    QPushButton* m_playPauseButton = nullptr;
    QPushButton* m_seekBackButton = nullptr;
    QPushButton* m_seekForwardButton = nullptr;
    QPushButton* m_volDownButton = nullptr;
    QPushButton* m_volUpButton = nullptr;
    QPushButton* m_muteButton = nullptr;
    QSlider* m_seekSlider = nullptr;
    QLabel* m_timeLabel = nullptr;
    QLabel* m_volumeLabel = nullptr;

    QPushButton* m_saveButton = nullptr;
    QPushButton* m_favoriteButton = nullptr;
    QPushButton* m_fullScreenButton = nullptr;
    QPushButton* m_closeButton = nullptr;
};