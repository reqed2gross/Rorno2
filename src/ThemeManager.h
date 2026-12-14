#pragma once

#include <QColor>
#include <QObject>
#include <QString>

class ThemeManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString themeName READ themeName WRITE setThemeName NOTIFY appearanceChanged)
    Q_PROPERTY(QString fontFamily READ fontFamily WRITE setFontFamily NOTIFY appearanceChanged)
    Q_PROPERTY(int fontSizePt READ fontSizePt WRITE setFontSizePt NOTIFY appearanceChanged)
    Q_PROPERTY(QColor bgColor READ bgColor NOTIFY appearanceChanged)
    Q_PROPERTY(QColor surfaceColor READ surfaceColor NOTIFY appearanceChanged)
    Q_PROPERTY(QColor textColor READ textColor NOTIFY appearanceChanged)
    Q_PROPERTY(QColor mutedText READ mutedText NOTIFY appearanceChanged)
    Q_PROPERTY(QColor accentColor READ accentColor NOTIFY appearanceChanged)

public:
    explicit ThemeManager(QObject *parent = nullptr);

    Q_INVOKABLE void applyAppearance(const QString &themeName, const QString &fontFamily, int fontSizePt);

    QString themeName() const;
    void setThemeName(const QString &name);

    QString fontFamily() const;
    void setFontFamily(const QString &family);

    int fontSizePt() const;
    void setFontSizePt(int sizePt);

    QColor bgColor() const;
    QColor surfaceColor() const;
    QColor textColor() const;
    QColor mutedText() const;
    QColor accentColor() const;

signals:
    void appearanceChanged();

private:
    QString defaultFontFamily() const;
    void rebuildPalette();

    QString m_themeName = QStringLiteral("Midnight");
    QString m_fontFamily;
    int m_fontSizePt = 12;

    QColor m_bgColor = QColor(QStringLiteral("#0F1115"));
    QColor m_surfaceColor = QColor(QStringLiteral("#161B26"));
    QColor m_textColor = QColor(QStringLiteral("#F8FAFC"));
    QColor m_mutedText = QColor(QStringLiteral("#94A3B8"));
    QColor m_accentColor = QColor(QStringLiteral("#2563EB"));
};