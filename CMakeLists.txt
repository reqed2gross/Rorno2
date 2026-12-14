cmake_minimum_required(VERSION 3.21)

project(Rule34App VERSION 1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core
    Gui
    Qml
    Quick
    QuickControls2
    Network
    Multimedia
)

qt_standard_project_setup(REQUIRES 6.8)

set(APP_SOURCES
    src/main.cpp
    src/AnimationController.h
    src/AnimationController.cpp
    src/FavoritesManager.h
    src/FavoritesManager.cpp
    src/HotkeysManager.h
    src/HotkeysManager.cpp
    src/MediaCache.h
    src/MediaCache.cpp
    src/PlatformHelper.h
    src/PlatformHelper.cpp
    src/Rule34Client.h
    src/Rule34Client.cpp
    src/SearchController.h
    src/SearchController.cpp
    src/SettingsManager.h
    src/SettingsManager.cpp
    src/TextWindow.h
    src/TextWindow.cpp
    src/ThemeManager.h
    src/ThemeManager.cpp
    src/appcontroller.h
    src/appcontroller.cpp
)

set(QML_FILES
    qml/Main.qml
    qml/WelcomeView.qml
    qml/InfoDialog.qml
    qml/LocalAuthView.qml
    qml/VideoSeekOverlay.qml
    qml/TimelineScrubPreview.qml
)

qt_add_executable(Rule34App
    ${APP_SOURCES}
)

qt_add_qml_module(Rule34App
    URI Rule34App
    VERSION 1.0
    QML_FILES ${QML_FILES}
    RESOURCES assets/Rorno.png
)

target_link_libraries(Rule34App PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Network
    Qt6::Multimedia
)

if(ANDROID)
    # Шаблоны Gradle/Manifest берутся из Qt (…/src/android/templates).
    # Папка android/ — только оверлей: AndroidManifest.xml и res/.
    # В ней НЕ должно быть build.gradle / settings.gradle / gradle.properties.
    set_target_properties(Rule34App PROPERTIES
        QT_ANDROID_ABIS "arm64-v8a"
        QT_ANDROID_MIN_SDK_VERSION 26
        QT_ANDROID_TARGET_SDK_VERSION 34
        QT_ANDROID_VERSION_CODE 1
        QT_ANDROID_VERSION_NAME "1.0"
        QT_ANDROID_PACKAGE_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/android"
    )

    # TLS на Android: Qt Network использует OpenSSL, а его .so в APK по умолчанию не кладутся
    # (ошибка "TLS initialization failed"). Берём готовые libssl_3.so / libcrypto_3.so (Qt 6.5+)
    # из KDAB/android_openssl. Нужен интернет при конфигурации CMake.
    # MARK: офлайн-вариант — склонировать репозиторий и вместо FetchContent написать
    #       include(D:/путь/к/android_openssl/android_openssl.cmake)
    include(FetchContent)
    FetchContent_Declare(
        android_openssl
        DOWNLOAD_EXTRACT_TIMESTAMP true
        URL https://github.com/KDAB/android_openssl/archive/refs/heads/master.zip
    )
    FetchContent_MakeAvailable(android_openssl)
    include(${android_openssl_SOURCE_DIR}/android_openssl.cmake)
    add_android_openssl_libraries(Rule34App)
endif()
