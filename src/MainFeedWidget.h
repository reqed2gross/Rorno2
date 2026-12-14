#pragma once

#include <QComboBox>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QPushButton>
#include <QWidget>

class MainFeedWidget : public QWidget
{
    Q_OBJECT

public:
    explicit MainFeedWidget(QWidget* parent = nullptr);

    void setStatusText(const QString& text);
    void setCounterText(const QString& text);
    void clearPosts();
    void addPostRow(const QString& title, int postIndex, bool isFavorite);
    QString searchTags() const;
    void setSearchTags(const QString& tags);
    QString blacklistText() const;
    void setBlacklistText(const QString& raw);
    void setSearchHistory(const QStringList& history);
    void setPanelsVisibility(bool hideCreds, bool hideBlacklist, bool hideStatus, bool hideTags);
    void focusSearchInput();
    bool isSearchInputFocused() const;
    bool isAnyInputFocused() const;

    QWidget* mediaContainerWidget() const { return m_mediaContainer; }
    QWidget* gridContainerWidget() const { return m_postsList; }
    QLabel* tagsLabelWidget() const { return m_statusLabel; }
    QLabel* statusLabelWidget() const { return m_statusLabel; }
    QLabel* counterLabelWidget() const { return m_counterLabel; }

signals:
    void searchRequested(const QString& tags);
    void blacklistChanged(const QString& raw);
    void favoritesFilterRequested(bool onlyFavorites);
    void detailsRequested();
    void settingsRequested();
    void postSelected(int postIndex);
    void backToWelcomeClicked();
    void exitRequested();

private:
    void setupUi();

    QWidget* m_topBar = nullptr;
    QLabel* m_headerTitle = nullptr;
    QLabel* m_counterLabel = nullptr;
    QPushButton* m_favoritesToggleBtn = nullptr;
    QPushButton* m_detailsButton = nullptr;
    QPushButton* m_settingsButton = nullptr;
    QPushButton* m_backButton = nullptr;
    QPushButton* m_exitButton = nullptr;

    QWidget* m_mediaContainer = nullptr;
    QComboBox* m_historyCombo = nullptr;
    QLineEdit* m_tagsEdit = nullptr;
    QPushButton* m_searchButton = nullptr;
    QLineEdit* m_blacklistEdit = nullptr;
    QPushButton* m_applyBlacklistBtn = nullptr;
    QLabel* m_statusLabel = nullptr;
    QListWidget* m_postsList = nullptr;

    bool m_onlyFavoritesMode = false;
    bool m_hideTags = false;
};