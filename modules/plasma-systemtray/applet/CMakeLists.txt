cmake_minimum_required(VERSION 3.22)

project(yaoshu-systemtray VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

set(QT_MAJOR_VERSION 6)

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQtDeclareLoggingCategory)
include(ECMQmlModule)

find_package(Qt6 REQUIRED COMPONENTS
    Core
    DBus
    Gui
    Quick
    Widgets
)

find_package(KF6 REQUIRED COMPONENTS
    Config
    CoreAddons
    I18n
    IconThemes
    StatusNotifierItem
    WidgetsAddons
    WindowSystem
)

find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)

add_subdirectory(libdbusmenuqt)

set(yaoshu_sni_SRCS
    statusnotifieritemhost.cpp
    statusnotifieritemhost.h
    statusnotifieritemsource.cpp
    statusnotifieritemsource.h
    systemtraytypes.cpp
    systemtraytypes.h
    yaoshusystemtray.cpp
    yaoshusystemtray.h
)

qt_add_dbus_interface(yaoshu_sni_SRCS
    ${KSTATUSNOTIFIERITEM_DBUS_INTERFACES_DIR}/kf6_org.kde.StatusNotifierWatcher.xml
    statusnotifierwatcher_interface
)

qt_add_dbus_interface(yaoshu_sni_SRCS
    ${CMAKE_CURRENT_SOURCE_DIR}/org.freedesktop.DBus.Properties.xml
    dbusproperties
)

set(statusnotifieritem_xml ${KSTATUSNOTIFIERITEM_DBUS_INTERFACES_DIR}/kf6_org.kde.StatusNotifierItem.xml)
set_source_files_properties(${statusnotifieritem_xml} PROPERTIES
    NO_NAMESPACE false
    INCLUDE "systemtraytypes.h"
    CLASSNAME OrgKdeStatusNotifierItem
)
qt_add_dbus_interface(yaoshu_sni_SRCS
    ${statusnotifieritem_xml}
    statusnotifieritem_interface
)

ecm_qt_declare_logging_category(yaoshu_sni_SRCS
    HEADER debug.h
    IDENTIFIER SYSTEM_TRAY
    CATEGORY_NAME org.yaoshu.systemtray
    DEFAULT_SEVERITY Warning
)

set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

plasma_add_applet(org.yaoshu.systemtray
    CPP_SOURCES
        ${yaoshu_sni_SRCS}
    QML_SOURCES
        qml/main.qml
        qml/config.qml
        qml/ConfigGeneral.qml
        qml/ThemeTokens.js
        qml/i18n.js
    RESOURCES
        main.xml
)

target_include_directories(org.yaoshu.systemtray PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_BINARY_DIR}
)

target_link_libraries(org.yaoshu.systemtray PRIVATE
    Qt6::DBus
    Qt6::Gui
    Qt6::Quick
    Qt6::Widgets
    KF6::ConfigCore
    KF6::CoreAddons
    KF6::I18n
    KF6::IconThemes
    KF6::WidgetsAddons
    KF6::WindowSystem
    Plasma::Plasma
    Plasma::PlasmaQuick
    dbusmenuqt
)
