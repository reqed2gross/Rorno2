#pragma once

#include <QColor>
#include <QLabel>
#include <QLineEdit>
#include <QPushButton>
#include <QString>
#include <QTimer>
#include <QWidget>

struct ApiCredentials
{
    QString apiKey;
    QString userId;

    bool isComplete() const
    {
        return !apiKey.trimmed().isEmpty() && !userId.trimmed().isEmpty();
    }
};

class ApiSettingsWidget : public QWidget
{
    Q_OBJECT

public:
    explicit ApiSettingsWidget(QWidget* parent = nullptr);

    void setDarkTheme(bool dark);
    ApiCredentials credentials() const;
    void loadFromStorage();
    void saveToStorage(const QString& apiKey, const QString& userId);

signals:
    void credentialsSaved(const QString& apiKey, const QString& userId);

private:
    void setupUi();
    void applyTheme();
    void togglePasswordVisibility();
    void onSaveClicked();
    void startStatusFlash(const QString& message, const QColor& accentColor);

    bool m_darkTheme = true;
    bool m_passwordVisible = false;

    QLineEdit* m_apiKeyEdit = nullptr;
    QLineEdit* m_userIdEdit = nullptr;
    QPushButton* m_toggleEyeBtn = nullptr;
    QPushButton* m_saveBtn = nullptr;
    QLabel* m_statusLabel = nullptr;

    QTimer* m_flashTimer = nullptr;
    int m_flashStep = 0;
    QColor m_activeStatusColor;
};