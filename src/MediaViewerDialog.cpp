#include "MediaViewerDialog.h"
#include "PlatformHelper.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHBoxLayout>
#include <QPixmap>
#include <QUrl>
#include <QVBoxLayout>

MediaViewerDialog::MediaViewerDialog(const PostItem& post,
                                     bool isFavorite,
                                     bool loopVideo,
                                     bool startMuted,
                                     int volumePercent,
                                     int seekStepSeconds,
                                     const QString& downloadDir,
                                     QWidget* parent)
    : QDialog(parent)
    , m_post(post)
    , m_isFavorite(isFavorite)
    , m_loopVideo(loopVideo)
    , m_startMuted(startMuted)
    , m_volumePercent(qBound(0, volumePercent, 100))
    , m_seekStepSeconds(qMax(1, seekStepSeconds))
    , m_downloadDir(downloadDir.trimmed().isEmpty() ? PlatformHelper::downloadsDir() : downloadDir.trimmed())
{
    setupUi();
    updateFavoriteButton();
    updateVolumeLabel();
    updateMuteButton();

    if (m_post.isVideo) {
        m_imageLabel->hide();
        m_videoWidget->show();
        m_videoControlsPanel->show();

        const QUrl mediaUrl = m_post.fileUrl.startsWith(QStringLiteral("http"))
                                  ? QUrl(m_post.fileUrl)
                                  : QUrl::fromLocalFile(m_post.fileUrl);
        m_player->setLoops(m_loopVideo ? QMediaPlayer::Infinite : QMediaPlayer::Once);
        m_audioOutput->setMuted(m_startMuted);
        m_audioOutput->setVolume(static_cast<float>(m_volumePercent) / 100.0f);
        m_player->setSource(mediaUrl);
        m_player->play();
        m_statusLabel->setText(QStringLiteral("Видео #%1").arg(m_post.id));
    } else {
        m_videoWidget->hide();
        m_videoControlsPanel->hide();
        m_imageLabel->show();

        QPixmap px;
        if (!m_post.fileUrl.isEmpty() && px.load(m_post.fileUrl)) {
            m_imageLabel->setPixmap(px.scaled(size(), Qt::KeepAspectRatio, Qt::SmoothTransformation));
            m_statusLabel->setText(QStringLiteral("Пост #%1 (%2x%3)")
                                       .arg(m_post.id)
                                       .arg(px.width())
                                       .arg(px.height()));
        } else {
            m_statusLabel->setText(QStringLiteral("Пост #%1 — нет локального файла для предпросмотра").arg(m_post.id));
        }
    }

    updatePlayButton();
}

MediaViewerDialog::~MediaViewerDialog()
{
    if (m_player) {
        m_player->stop();
    }
}

void MediaViewerDialog::setupUi()
{
    setWindowTitle(QStringLiteral("Просмотр #%1").arg(m_post.id));
    setStyleSheet(QStringLiteral(
        "QDialog { background-color: #0D1017; color: #F8FAFC; font-size: 15px; font-family: \"Segoe UI\"; }"
        "QLabel { color: #E2E8F0; }"
        "QPushButton { background-color: #1E293B; color: #FFFFFF; border: 1px solid #334155;"
        "  border-radius: 12px; padding: 10px 12px; font-weight: 600; min-height: 46px; }"
        "QPushButton:pressed { background-color: #2563EB; }"
        "QSlider::groove:horizontal { height: 8px; background: #1E293B; border-radius: 4px; }"
        "QSlider::handle:horizontal { width: 22px; height: 22px; margin: -7px 0; border-radius: 11px; background: #E09145; }"
        ));

#ifdef Q_OS_ANDROID
    showMaximized();
#else
    resize(440, 820);
#endif

    auto* mainLayout = new QVBoxLayout(this);
    mainLayout->setContentsMargins(12, 12, 12, 12);
    mainLayout->setSpacing(10);

    m_statusLabel = new QLabel(QStringLiteral("Загрузка медиа..."), this);
    m_statusLabel->setWordWrap(true);
    mainLayout->addWidget(m_statusLabel);

    m_imageLabel = new QLabel(this);
    m_imageLabel->setAlignment(Qt::AlignCenter);
    m_imageLabel->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);
    mainLayout->addWidget(m_imageLabel, 1);

    m_videoWidget = new QVideoWidget(this);
    m_videoWidget->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);
    mainLayout->addWidget(m_videoWidget, 1);

    m_player = new QMediaPlayer(this);
    m_audioOutput = new QAudioOutput(this);
    m_audioOutput->setVolume(static_cast<float>(m_volumePercent) / 100.0f);
    m_audioOutput->setMuted(m_startMuted);
    m_player->setAudioOutput(m_audioOutput);
    m_player->setVideoOutput(m_videoWidget);
    m_player->setLoops(m_loopVideo ? QMediaPlayer::Infinite : QMediaPlayer::Once);

    m_videoControlsPanel = new QWidget(this);
    auto* videoLayout = new QVBoxLayout(m_videoControlsPanel);
    videoLayout->setContentsMargins(0, 4, 0, 4);
    videoLayout->setSpacing(8);

    auto* seekRow = new QHBoxLayout();
    m_seekSlider = new QSlider(Qt::Horizontal, m_videoControlsPanel);
    m_seekSlider->setRange(0, 0);
    m_timeLabel = new QLabel(QStringLiteral("00:00 / 00:00"), m_videoControlsPanel);
    seekRow->addWidget(m_seekSlider, 1);
    seekRow->addWidget(m_timeLabel);

    auto* playRow = new QHBoxLayout();
    playRow->setSpacing(8);
    m_seekBackButton = new QPushButton(QStringLiteral("-%1с").arg(m_seekStepSeconds), m_videoControlsPanel);
    m_playPauseButton = new QPushButton(QStringLiteral("Пауза"), m_videoControlsPanel);
    m_seekForwardButton = new QPushButton(QStringLiteral("+%1с").arg(m_seekStepSeconds), m_videoControlsPanel);
    playRow->addWidget(m_seekBackButton);
    playRow->addWidget(m_playPauseButton, 1);
    playRow->addWidget(m_seekForwardButton);

    auto* volRow = new QHBoxLayout();
    volRow->setSpacing(8);
    m_volDownButton = new QPushButton(QStringLiteral("Vol -"), m_videoControlsPanel);
    m_volumeLabel = new QLabel(m_videoControlsPanel);
    m_muteButton = new QPushButton(m_videoControlsPanel);
    m_volUpButton = new QPushButton(QStringLiteral("Vol +"), m_videoControlsPanel);
    volRow->addWidget(m_volDownButton);
    volRow->addWidget(m_volumeLabel);
    volRow->addWidget(m_muteButton);
    volRow->addWidget(m_volUpButton);

    videoLayout->addLayout(seekRow);
    videoLayout->addLayout(playRow);
    videoLayout->addLayout(volRow);
    mainLayout->addWidget(m_videoControlsPanel);

    auto* bottomBar = new QHBoxLayout();
    bottomBar->setSpacing(8);

    m_saveButton = new QPushButton(QStringLiteral("Сохранить"), this);
    m_favoriteButton = new QPushButton(this);
    m_fullScreenButton = new QPushButton(QStringLiteral("Полный экран"), this);
    m_closeButton = new QPushButton(QStringLiteral("Закрыть"), this);

    bottomBar->addWidget(m_saveButton);
    bottomBar->addWidget(m_favoriteButton, 1);
    bottomBar->addWidget(m_fullScreenButton);
    bottomBar->addWidget(m_closeButton);
    mainLayout->addLayout(bottomBar);

    connect(m_playPauseButton, &QPushButton::clicked, this, &MediaViewerDialog::onTogglePlayClicked);
    connect(m_seekBackButton, &QPushButton::clicked, this, &MediaViewerDialog::onSeekBackClicked);
    connect(m_seekForwardButton, &QPushButton::clicked, this, &MediaViewerDialog::onSeekForwardClicked);
    connect(m_volDownButton, &QPushButton::clicked, this, &MediaViewerDialog::onVolumeDownClicked);
    connect(m_volUpButton, &QPushButton::clicked, this, &MediaViewerDialog::onVolumeUpClicked);
    connect(m_muteButton, &QPushButton::clicked, this, &MediaViewerDialog::onToggleMuteClicked);
    connect(m_saveButton, &QPushButton::clicked, this, &MediaViewerDialog::onSaveMediaClicked);
    connect(m_favoriteButton, &QPushButton::clicked, this, &MediaViewerDialog::onToggleFavoriteClicked);
    connect(m_fullScreenButton, &QPushButton::clicked, this, &MediaViewerDialog::onToggleFullScreenClicked);
    connect(m_closeButton, &QPushButton::clicked, this, &QDialog::accept);

    connect(m_seekSlider, &QSlider::sliderMoved, m_player, &QMediaPlayer::setPosition);
    connect(m_player, &QMediaPlayer::positionChanged, this, &MediaViewerDialog::onPositionChanged);
    connect(m_player, &QMediaPlayer::durationChanged, this, &MediaViewerDialog::onDurationChanged);
    connect(m_player, &QMediaPlayer::playbackStateChanged, this, [this](QMediaPlayer::PlaybackState) {
        updatePlayButton();
    });
}

void MediaViewerDialog::onTogglePlayClicked()
{
    if (!m_player) {
        return;
    }
    if (m_player->playbackState() == QMediaPlayer::PlayingState) {
        m_player->pause();
    } else {
        m_player->play();
    }
    updatePlayButton();
}

void MediaViewerDialog::onSeekBackClicked()
{
    if (!m_player) {
        return;
    }
    const qint64 stepMs = static_cast<qint64>(m_seekStepSeconds) * 1000;
    m_player->setPosition(qMax<qint64>(0, m_player->position() - stepMs));
}

void MediaViewerDialog::onSeekForwardClicked()
{
    if (!m_player) {
        return;
    }
    const qint64 stepMs = static_cast<qint64>(m_seekStepSeconds) * 1000;
    const qint64 dur = m_player->duration();
    const qint64 nextPos = dur > 0 ? qMin(dur, m_player->position() + stepMs) : (m_player->position() + stepMs);
    m_player->setPosition(nextPos);
}

void MediaViewerDialog::onVolumeDownClicked()
{
    m_volumePercent = qBound(0, m_volumePercent - 5, 100);
    m_audioOutput->setVolume(static_cast<float>(m_volumePercent) / 100.0f);
    updateVolumeLabel();
    emit volumeChanged(m_volumePercent);
}

void MediaViewerDialog::onVolumeUpClicked()
{
    m_volumePercent = qBound(0, m_volumePercent + 5, 100);
    m_audioOutput->setVolume(static_cast<float>(m_volumePercent) / 100.0f);
    updateVolumeLabel();
    emit volumeChanged(m_volumePercent);
}

void MediaViewerDialog::onToggleMuteClicked()
{
    const bool nextMuted = !m_audioOutput->isMuted();
    m_audioOutput->setMuted(nextMuted);
    updateMuteButton();
}

void MediaViewerDialog::onSaveMediaClicked()
{
    if (m_post.fileUrl.isEmpty() || !QFileInfo::exists(m_post.fileUrl)) {
        m_statusLabel->setText(QStringLiteral("Локальный файл #%1 ещё не загружен в кэш.").arg(m_post.id));
        return;
    }
    QDir().mkpath(m_downloadDir);
    const QString suffix = QFileInfo(m_post.fileUrl).suffix();
    const QString fileName = suffix.isEmpty()
                                 ? QStringLiteral("rorno_%1").arg(m_post.id)
                                 : QStringLiteral("rorno_%1.%2").arg(m_post.id, suffix);
    const QString targetPath = QDir(m_downloadDir).filePath(fileName);
    if (QFileInfo::exists(targetPath)) {
        QFile::remove(targetPath);
    }
    if (QFile::copy(m_post.fileUrl, targetPath)) {
        m_statusLabel->setText(QStringLiteral("Сохранено: %1").arg(targetPath));
        emit mediaSaved(targetPath);
    } else {
        m_statusLabel->setText(QStringLiteral("Не удалось сохранить файл #%1").arg(m_post.id));
    }
}

void MediaViewerDialog::onToggleFavoriteClicked()
{
    m_isFavorite = !m_isFavorite;
    updateFavoriteButton();
    emit favoriteToggled(m_post.id, m_isFavorite);
}

void MediaViewerDialog::onToggleFullScreenClicked()
{
    if (isFullScreen()) {
        showNormal();
#ifdef Q_OS_ANDROID
        showMaximized();
#endif
        m_fullScreenButton->setText(QStringLiteral("Полный экран"));
    } else {
        showFullScreen();
        m_fullScreenButton->setText(QStringLiteral("Обычный вид"));
    }
}

void MediaViewerDialog::onPositionChanged(qint64 positionMs)
{
    if (!m_seekSlider->isSliderDown()) {
        m_seekSlider->setValue(static_cast<int>(positionMs));
    }
    m_timeLabel->setText(
        QStringLiteral("%1 / %2").arg(formatTime(positionMs), formatTime(m_player->duration()))
        );
}

void MediaViewerDialog::onDurationChanged(qint64 durationMs)
{
    m_seekSlider->setRange(0, static_cast<int>(durationMs));
    m_timeLabel->setText(
        QStringLiteral("%1 / %2").arg(formatTime(m_player->position()), formatTime(durationMs))
        );
}

void MediaViewerDialog::updateFavoriteButton()
{
    m_favoriteButton->setText(
        m_isFavorite ? QStringLiteral("★ В избранном") : QStringLiteral("☆ В избранное")
        );
}

void MediaViewerDialog::updatePlayButton()
{
    if (!m_playPauseButton || !m_player) {
        return;
    }
    m_playPauseButton->setText(
        m_player->playbackState() == QMediaPlayer::PlayingState
            ? QStringLiteral("Пауза")
            : QStringLiteral("Воспроизвести")
        );
}

void MediaViewerDialog::updateMuteButton()
{
    if (!m_muteButton || !m_audioOutput) {
        return;
    }
    m_muteButton->setText(m_audioOutput->isMuted() ? QStringLiteral("Без звука") : QStringLiteral("Звук"));
}

void MediaViewerDialog::updateVolumeLabel()
{
    if (m_volumeLabel) {
        m_volumeLabel->setText(QStringLiteral("%1%").arg(m_volumePercent));
    }
}

QString MediaViewerDialog::formatTime(qint64 ms)
{
    const qint64 totalSec = qMax<qint64>(0, ms / 1000);
    const qint64 mins = totalSec / 60;
    const qint64 secs = totalSec % 60;
    return QStringLiteral("%1:%2")
        .arg(mins, 2, 10, QLatin1Char('0'))
        .arg(secs, 2, 10, QLatin1Char('0'));
}