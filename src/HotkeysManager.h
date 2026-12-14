#pragma once

#include <QObject>
#include <QString>

class HotkeysManager : public QObject
{
    Q_OBJECT

public:
    explicit HotkeysManager(QObject *parent = nullptr);

    Q_INVOKABLE QString helpSectionText() const;
};