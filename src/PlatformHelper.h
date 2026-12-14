#pragma once

#include <QObject>
#include <QString>

class PlatformHelper : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool isAndroid READ isAndroid CONSTANT)
    Q_PROPERTY(QString appDataDir READ appDataDir CONSTANT)
    Q_PROPERTY(QString cacheDir READ cacheDir CONSTANT)
    Q_PROPERTY(QString downloadsDir READ downloadsDir CONSTANT)
    Q_PROPERTY(QString favoritesMediaDir READ favoritesMediaDir CONSTANT)
    Q_PROPERTY(QString publicDownloadsLabel READ publicDownloadsLabel CONSTANT)

public:
    explicit PlatformHelper(QObject *parent = nullptr);

    bool isAndroid() const;
    QString appDataDir() const;
    QString cacheDir() const;
    QString downloadsDir() const;
    QString favoritesMediaDir() const;
    QString publicDownloadsLabel() const;

    // Android 10+: копирует файл в публичную папку Download/Rorno через MediaStore
    // (scoped storage). Возвращает отображаемый путь или пустую строку при ошибке.
    // Потокобезопасно, вызывается из рабочего потока.
    QString publishToDownloads(const QString &srcPath, const QString &displayName, QString *errorOut = nullptr) const;
};
