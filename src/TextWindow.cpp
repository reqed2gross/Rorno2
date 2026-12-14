#include "TextWindow.h"

#include <QRegularExpression>
#include <QStringList>

TextWindow::TextWindow(QObject *parent)
    : QObject(parent)
{
}

QString TextWindow::formatPostTags(const QString &tags) const
{
    const QStringList parts = tags.split(QRegularExpression(QStringLiteral("\\s+")), Qt::SkipEmptyParts);
    QStringList formatted;
    for (const QString &p : parts) {
        formatted.append(QLatin1Char('#') + p.trimmed());
    }
    return formatted.join(QStringLiteral("  "));
}

QString TextWindow::buildPostDetailsMap(const QVariantMap &postMap, const QString &extraInfo) const
{
    const QString id = postMap.value(QStringLiteral("id")).toString();
    const QString width = postMap.value(QStringLiteral("width")).toString();
    const QString height = postMap.value(QStringLiteral("height")).toString();
    const bool isVideo = postMap.value(QStringLiteral("isVideo")).toBool();
    const QString previewUrl = postMap.value(QStringLiteral("previewUrl")).toString();
    const QString fileUrl = postMap.value(QStringLiteral("fileUrl")).toString();
    const QString tags = postMap.value(QStringLiteral("tags")).toString();

    QStringList lines;
    lines << QStringLiteral("ID: %1").arg(id);
    lines << QStringLiteral("Тип: %1").arg(isVideo ? QStringLiteral("Видео") : QStringLiteral("Изображение"));
    lines << QStringLiteral("Разрешение: %1 x %2").arg(width, height);
    lines << QStringLiteral("Превью: %1").arg(previewUrl);
    lines << QStringLiteral("Файл: %1").arg(fileUrl);
    if (!extraInfo.trimmed().isEmpty()) {
        lines << QStringLiteral("Дополнительно: %1").arg(extraInfo.trimmed());
    }
    lines << QStringLiteral("Теги:\n%1").arg(tags);
    return lines.join(QLatin1Char('\n'));
}