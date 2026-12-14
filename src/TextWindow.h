#pragma once

#include <QObject>
#include <QString>
#include <QVariantMap>

class TextWindow : public QObject
{
    Q_OBJECT

public:
    explicit TextWindow(QObject *parent = nullptr);

    Q_INVOKABLE QString formatPostTags(const QString &tags) const;
    Q_INVOKABLE QString buildPostDetailsMap(const QVariantMap &postMap, const QString &extraInfo = QString()) const;
};