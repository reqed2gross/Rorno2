#include "ThemeManager.h"

#include <QFontDatabase>

ThemeManager::ThemeManager(QObject *parent)
    : QObject(parent)
{
    m_fontFamily = defaultFontFamily();
    rebuildPalette();
}

QString ThemeManager::defaultFontFamily() const
{
    const QString sysFont = QFontDatabase::systemFont(QFontDatabase::GeneralFont).family().trimmed();
    return sysFont.isEmpty() ? QStringLiteral("sans-serif") : sysFont;
}

QString ThemeManager::themeName() const
{
    return m_themeName;
}

void ThemeManager::setThemeName(const QString &name)
{
    const QString clean = name.trimmed().isEmpty() ? QStringLiteral("Midnight") : name.trimmed();
    if (m_themeName == clean) {
        return;
    }
    m_themeName = clean;
    rebuildPalette();
    emit appearanceChanged();
}

QString ThemeManager::fontFamily() const
{
    return m_fontFamily;
}

void ThemeManager::setFontFamily(const QString &family)
{
    const QString clean = family.trimmed().isEmpty() ? defaultFontFamily() : family.trimmed();
    if (m_fontFamily == clean) {
        return;
    }
    m_fontFamily = clean;
    emit appearanceChanged();
}

int ThemeManager::fontSizePt() const
{
    return m_fontSizePt;
}

void ThemeManager::setFontSizePt(int sizePt)
{
    const int clamped = qBound(10, sizePt, 24);
    if (m_fontSizePt == clamped) {
        return;
    }
    m_fontSizePt = clamped;
    emit appearanceChanged();
}

void ThemeManager::applyAppearance(const QString &themeName, const QString &fontFamily, int fontSizePt)
{
    const QString cleanTheme = themeName.trimmed().isEmpty() ? QStringLiteral("Midnight") : themeName.trimmed();
    const QString cleanFont = fontFamily.trimmed().isEmpty() ? defaultFontFamily() : fontFamily.trimmed();
    const int clampedPt = qBound(10, fontSizePt, 24);

    bool changed = false;
    if (m_themeName != cleanTheme) {
        m_themeName = cleanTheme;
        rebuildPalette();
        changed = true;
    }
    if (m_fontFamily != cleanFont) {
        m_fontFamily = cleanFont;
        changed = true;
    }
    if (m_fontSizePt != clampedPt) {
        m_fontSizePt = clampedPt;
        changed = true;
    }

    if (changed) {
        emit appearanceChanged();
    }
}

QColor ThemeManager::bgColor() const
{
    return m_bgColor;
}

QColor ThemeManager::surfaceColor() const
{
    return m_surfaceColor;
}

QColor ThemeManager::textColor() const
{
    return m_textColor;
}

QColor ThemeManager::mutedText() const
{
    return m_mutedText;
}

QColor ThemeManager::accentColor() const
{
    return m_accentColor;
}

void ThemeManager::rebuildPalette()
{
    const QString key = m_themeName.trimmed().toLower();

    if (key == QStringLiteral("daylight")) {
        m_bgColor = QColor(QStringLiteral("#F8FAFC"));
        m_surfaceColor = QColor(QStringLiteral("#E2E8F0"));
        m_textColor = QColor(QStringLiteral("#0F172A"));
        m_mutedText = QColor(QStringLiteral("#475569"));
        m_accentColor = QColor(QStringLiteral("#1D4ED8"));
    } else if (key == QStringLiteral("amoled")) {
        m_bgColor = QColor(QStringLiteral("#000000"));
        m_surfaceColor = QColor(QStringLiteral("#0B0B0F"));
        m_textColor = QColor(QStringLiteral("#F8FAFC"));
        m_mutedText = QColor(QStringLiteral("#94A3B8"));
        m_accentColor = QColor(QStringLiteral("#3B82F6"));
    } else if (key == QStringLiteral("crimson")) {
        m_bgColor = QColor(QStringLiteral("#140B0E"));
        m_surfaceColor = QColor(QStringLiteral("#211116"));
        m_textColor = QColor(QStringLiteral("#FFF1F2"));
        m_mutedText = QColor(QStringLiteral("#FDA4AF"));
        m_accentColor = QColor(QStringLiteral("#E11D48"));
    } else if (key == QStringLiteral("emerald")) {
        m_bgColor = QColor(QStringLiteral("#091410"));
        m_surfaceColor = QColor(QStringLiteral("#11211B"));
        m_textColor = QColor(QStringLiteral("#ECFDF5"));
        m_mutedText = QColor(QStringLiteral("#86EFAC"));
        m_accentColor = QColor(QStringLiteral("#10B981"));
    } else if (key == QStringLiteral("cyberpunk")) {
        m_bgColor = QColor(QStringLiteral("#0D0A1A"));
        m_surfaceColor = QColor(QStringLiteral("#17122B"));
        m_textColor = QColor(QStringLiteral("#F5F3FF"));
        m_mutedText = QColor(QStringLiteral("#A78BFA"));
        m_accentColor = QColor(QStringLiteral("#A855F7"));
    } else if (key == QStringLiteral("amber")) {
        m_bgColor = QColor(QStringLiteral("#12100E"));
        m_surfaceColor = QColor(QStringLiteral("#1E1A16"));
        m_textColor = QColor(QStringLiteral("#FFFBEB"));
        m_mutedText = QColor(QStringLiteral("#A8A29E"));
        m_accentColor = QColor(QStringLiteral("#F59E0B"));
    } else if (key == QStringLiteral("nord")) {
        m_bgColor = QColor(QStringLiteral("#181C24"));
        m_surfaceColor = QColor(QStringLiteral("#222834"));
        m_textColor = QColor(QStringLiteral("#ECEFF4"));
        m_mutedText = QColor(QStringLiteral("#9AA5B8"));
        m_accentColor = QColor(QStringLiteral("#38BDF8"));
    } else {
        m_bgColor = QColor(QStringLiteral("#0F1115"));
        m_surfaceColor = QColor(QStringLiteral("#161B26"));
        m_textColor = QColor(QStringLiteral("#F8FAFC"));
        m_mutedText = QColor(QStringLiteral("#94A3B8"));
        m_accentColor = QColor(QStringLiteral("#2563EB"));
    }
}