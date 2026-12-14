#pragma once

#include <QGraphicsOpacityEffect>
#include <QLabel>
#include <QPropertyAnimation>
#include <QPushButton>
#include <QStringList>
#include <QTimer>
#include <QWidget>

class WelcomeOverlay : public QWidget
{
    Q_OBJECT

public:
    explicit WelcomeOverlay(QWidget* parent = nullptr);

    void startIntro();
    void dismissOverlay();

signals:
    void openFeedRequested();
    void overlayDismissed();

protected:
    void paintEvent(QPaintEvent* event) override;
    void resizeEvent(QResizeEvent* event) override;

private:
    void rotateGreeting();

    QWidget* m_card = nullptr;
    QLabel* m_titleLabel = nullptr;
    QLabel* m_greetingLabel = nullptr;
    QPushButton* m_openButton = nullptr;

    QGraphicsOpacityEffect* m_opacityEffect = nullptr;
    QPropertyAnimation* m_fadeAnim = nullptr;
    QTimer m_greetingTimer;

    QStringList m_greetings;
    int m_greetingIndex = 0;
};