/*
    SPDX-FileCopyrightText: 2026 G-Arantd (my-yao-shu)
    SPDX-FileCopyrightText: 2015 Marco Martin <mart@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "yaoshusystemtray.h"

#include "debug.h"
#include "statusnotifieritemhost.h"
#include "statusnotifieritemsource.h"

#include <KAcceleratorManager>
#include <KWaylandExtras>
#include <KWindowSystem>

#include <Plasma/Applet>
#include <PlasmaQuick/AppletQuickItem>

#include <QGuiApplication>
#include <QIcon>
#include <QMenu>
#include <QPointer>
#include <QQuickItem>
#include <QQuickWindow>
#include <QScreen>
#include <QTimer>

using namespace Qt::StringLiterals;

static void showTrayMenuWayland(QMenu *menu, QQuickItem *trayItem, Plasma::Types::Location location)
{
    QWindow *trayWindow = trayItem ? trayItem->window() : nullptr;
    if (!trayWindow) {
        qCWarning(SYSTEM_TRAY) << "Cannot position context menu: tray item has no window";
        return;
    }

    menu->winId();
    QWindow *menuWindow = menu->windowHandle();
    if (!menuWindow) {
        return;
    }

    const QRect anchorRect = trayItem->mapRectToScene(QRectF(QPointF(0, 0), trayItem->size())).toRect();

    Qt::Edges anchor;
    Qt::Edges gravity;
    switch (location) {
    case Plasma::Types::Location::TopEdge:
        anchor = Qt::BottomEdge;
        gravity = Qt::BottomEdge;
        if (qGuiApp->isLeftToRight()) {
            anchor |= Qt::LeftEdge;
            gravity |= Qt::RightEdge;
        } else {
            anchor |= Qt::RightEdge;
            gravity |= Qt::LeftEdge;
        }
        break;
    case Plasma::Types::Location::BottomEdge:
        anchor = Qt::TopEdge;
        gravity = Qt::TopEdge;
        if (qGuiApp->isLeftToRight()) {
            anchor |= Qt::LeftEdge;
            gravity |= Qt::RightEdge;
        } else {
            anchor |= Qt::RightEdge;
            gravity |= Qt::LeftEdge;
        }
        break;
    case Plasma::Types::Location::LeftEdge:
        anchor = Qt::RightEdge | Qt::TopEdge;
        gravity = Qt::RightEdge | Qt::BottomEdge;
        break;
    case Plasma::Types::Location::RightEdge:
        anchor = Qt::LeftEdge | Qt::TopEdge;
        gravity = Qt::LeftEdge | Qt::BottomEdge;
        break;
    default:
        anchor = Qt::LeftEdge | Qt::BottomEdge;
        gravity = Qt::RightEdge | Qt::BottomEdge;
        break;
    }

    menuWindow->setTransientParent(trayWindow);
    menuWindow->setProperty("_q_waylandPopupAnchorRect", anchorRect);
    menuWindow->setProperty("_q_waylandPopupAnchor", QVariant::fromValue(anchor));
    menuWindow->setProperty("_q_waylandPopupGravity", QVariant::fromValue(gravity));

    if (QScreen *screen = trayWindow->screen()) {
        menu->popup(screen->geometry().topLeft());
    } else {
        menu->popup(QPoint(0, 0));
    }
}

YaoShuTrayModel::YaoShuTrayModel(QObject *parent)
    : QAbstractListModel(parent)
{
    auto *host = StatusNotifierItemHost::self();
    connect(host, &StatusNotifierItemHost::itemAdded, this, &YaoShuTrayModel::onItemAdded);
    connect(host, &StatusNotifierItemHost::itemRemoved, this, &YaoShuTrayModel::onItemRemoved);

    const auto existing = host->services();
    for (const QString &service : existing) {
        onItemAdded(service);
    }
}

int YaoShuTrayModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) {
        return 0;
    }
    return m_services.size();
}

QVariant YaoShuTrayModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_services.size()) {
        return {};
    }

    const QString &service = m_services.at(index.row());
    auto *source = StatusNotifierItemHost::self()->itemForService(service);
    if (!source) {
        return {};
    }

    const bool needsAttention = (source->status() == QLatin1String("NeedsAttention"));

    switch (role) {
    case ServiceRole:
        return service;
    case ItemIdRole:
        return source->id();
    case TitleRole: {
        if (!source->title().isEmpty()) {
            return source->title();
        }
        if (!source->toolTipTitle().isEmpty()) {
            return source->toolTipTitle();
        }
        if (!source->id().isEmpty()) {
            return source->id();
        }
        return source->processName();
    }
    case ToolTipTitleRole: {
        if (!source->toolTipTitle().isEmpty()) {
            return source->toolTipTitle();
        }
        if (!source->title().isEmpty()) {
            return source->title();
        }
        return source->id();
    }
    case ToolTipSubTitleRole:
        return source->toolTipSubTitle();
    case IconRole: {
        QIcon icon;
        if (needsAttention) {
            icon = source->attentionIcon();
            if (icon.isNull() && !source->attentionIconName().isEmpty()) {
                icon = QIcon::fromTheme(source->attentionIconName());
            }
        }
        if (icon.isNull()) {
            icon = source->icon();
        }
        if (icon.isNull() && !source->iconName().isEmpty()) {
            icon = QIcon::fromTheme(source->iconName());
        }
        if (icon.isNull()) {
            icon = QIcon::fromTheme(QStringLiteral("application-x-executable"));
        }
        return QVariant::fromValue(icon);
    }
    case IconNameRole:
        return needsAttention && !source->attentionIconName().isEmpty()
            ? source->attentionIconName()
            : source->iconName();
    case CategoryRole:
        return source->category();
    case StatusRole:
        return source->status();
    case NeedsAttentionRole:
        return needsAttention;
    case ItemIsMenuRole:
        return source->itemIsMenu();
    default:
        return {};
    }
}

QHash<int, QByteArray> YaoShuTrayModel::roleNames() const
{
    return {
        {ServiceRole, QByteArrayLiteral("service")},
        {ItemIdRole, QByteArrayLiteral("itemId")},
        {TitleRole, QByteArrayLiteral("title")},
        {ToolTipTitleRole, QByteArrayLiteral("toolTipTitle")},
        {ToolTipSubTitleRole, QByteArrayLiteral("toolTipSubTitle")},
        {IconRole, QByteArrayLiteral("icon")},
        {IconNameRole, QByteArrayLiteral("iconName")},
        {CategoryRole, QByteArrayLiteral("category")},
        {StatusRole, QByteArrayLiteral("status")},
        {NeedsAttentionRole, QByteArrayLiteral("needsAttention")},
        {ItemIsMenuRole, QByteArrayLiteral("itemIsMenu")},
    };
}

bool YaoShuTrayModel::hasAttention() const
{
    return m_hasAttention;
}

void YaoShuTrayModel::onItemAdded(const QString &service)
{
    if (m_services.contains(service)) {
        return;
    }

    const int row = m_services.size();
    beginInsertRows(QModelIndex(), row, row);
    m_services.append(service);
    endInsertRows();

    attachSource(service);
    updateAttentionState();
    Q_EMIT countChanged();
}

void YaoShuTrayModel::onItemRemoved(const QString &service)
{
    const int row = m_services.indexOf(service);
    if (row < 0) {
        return;
    }

    beginRemoveRows(QModelIndex(), row, row);
    m_services.removeAt(row);
    endRemoveRows();

    updateAttentionState();
    Q_EMIT countChanged();
}

void YaoShuTrayModel::attachSource(const QString &service)
{
    auto *source = StatusNotifierItemHost::self()->itemForService(service);
    if (!source) {
        return;
    }

    connect(source, &StatusNotifierItemSource::dataUpdated, this, [this, service]() {
        const int row = m_services.indexOf(service);
        if (row >= 0) {
            const QModelIndex idx = index(row);
            Q_EMIT dataChanged(idx, idx);
            updateAttentionState();
        }
    });
}

void YaoShuTrayModel::updateAttentionState()
{
    bool attention = false;
    auto *host = StatusNotifierItemHost::self();
    for (const QString &service : std::as_const(m_services)) {
        if (auto *source = host->itemForService(service)) {
            if (source->status() == QLatin1String("NeedsAttention")) {
                attention = true;
                break;
            }
        }
    }
    if (m_hasAttention != attention) {
        m_hasAttention = attention;
        Q_EMIT attentionChanged();
    }
}

YaoShuSystemTray::YaoShuSystemTray(QObject *parent, const KPluginMetaData &data, const QVariantList &args)
    : Plasma::Containment(parent, data, args)
    , m_model(new YaoShuTrayModel(this))
{
    setHasConfigurationInterface(true);
    connect(m_model, &YaoShuTrayModel::countChanged, this, &YaoShuSystemTray::itemCountChanged);
    connect(m_model, &YaoShuTrayModel::attentionChanged, this, &YaoShuSystemTray::hasAttentionChanged);
    connect(this, &Plasma::Containment::appletAdded, this, [this](Plasma::Applet *applet) {
        if (applet) {
            disconnect(applet, &Plasma::Applet::activated, this, &Plasma::Applet::activated);
            attachChildApplet(applet);
        }
    });
}

void YaoShuSystemTray::init()
{
    Plasma::Containment::init();
    // Defer creating required background services until restored child applets are loaded
    QTimer::singleShot(0, this, &YaoShuSystemTray::ensureBackgroundServices);
}

void YaoShuSystemTray::ensureBackgroundServices()
{
    if (m_servicesEnsured) {
        return;
    }
    m_servicesEnsured = true;

    // Keep native Plasma toast notifications and Klipper (copy/paste + Meta+V) alive headlessly
    static const QStringList requiredIds = {
        u"org.kde.plasma.notifications"_s,
        u"org.kde.plasma.clipboard"_s,
    };

    for (const QString &pluginId : requiredIds) {
        bool exists = false;
        const auto current = applets();
        for (Plasma::Applet *a : current) {
            if (a && !a->destroyed() && a->pluginMetaData().pluginId() == pluginId) {
                exists = true;
                attachChildApplet(a);
                break;
            }
        }
        if (!exists) {
            auto *created = createApplet(pluginId, QVariantList{u"org.kde.plasma:force-create"_s});
            attachChildApplet(created);
        }
    }
}

void YaoShuSystemTray::attachChildApplet(Plasma::Applet *applet)
{
    if (!applet || applet->destroyed() || !m_hiddenServicesParent) {
        return;
    }
    if (auto *quickItem = PlasmaQuick::AppletQuickItem::itemForApplet(applet)) {
        quickItem->setParentItem(m_hiddenServicesParent);
        quickItem->setPosition(QPointF(0, 0));
        quickItem->setSize(QSizeF(28, 30));
        quickItem->setOpacity(0.0);
        quickItem->setEnabled(false);
        quickItem->setVisible(true);
    }
}

void YaoShuSystemTray::attachBackgroundServices(QQuickItem *hiddenParent)
{
    m_hiddenServicesParent = hiddenParent;
    ensureBackgroundServices();
    const auto current = applets();
    for (Plasma::Applet *a : current) {
        attachChildApplet(a);
    }
}

QAbstractItemModel *YaoShuSystemTray::itemsModel() const
{
    return m_model;
}

int YaoShuSystemTray::itemCount() const
{
    return m_model->rowCount();
}

bool YaoShuSystemTray::hasAttention() const
{
    return m_model->hasAttention();
}

void YaoShuSystemTray::activate(const QString &service, QPoint pos, QQuickItem *trayItem)
{
    auto *source = StatusNotifierItemHost::self()->itemForService(service);
    if (!source) {
        qCWarning(SYSTEM_TRAY) << "activate: Could not find item for service" << service;
        return;
    }

    connect(
        source,
        &StatusNotifierItemSource::activateResult,
        this,
        [this, service, pos, trayItem = QPointer<QQuickItem>{trayItem}](bool res) {
            if (!res && trayItem) {
                openContextMenu(service, pos, trayItem);
            }
        },
        Qt::SingleShotConnection);

    if (KWindowSystem::isPlatformWayland()) {
        QWindow *window = trayItem ? trayItem->window() : nullptr;
        auto tokenFuture = KWaylandExtras::xdgActivationToken(window, {});
        tokenFuture.then(source, [source, pos](const QString &token) {
            source->provideXdgActivationToken(token);
            source->activate(pos.x(), pos.y());
        });
    } else {
        source->activate(pos.x(), pos.y());
    }
}

void YaoShuSystemTray::secondaryActivate(const QString &service, QPoint pos)
{
    auto *source = StatusNotifierItemHost::self()->itemForService(service);
    if (!source) {
        qCWarning(SYSTEM_TRAY) << "secondaryActivate: Could not find item for service" << service;
        return;
    }

    if (KWindowSystem::isPlatformWayland()) {
        auto tokenFuture = KWaylandExtras::xdgActivationToken(nullptr, {});
        tokenFuture.then(source, [source, pos](const QString &token) {
            source->provideXdgActivationToken(token);
            source->secondaryActivate(pos.x(), pos.y());
        });
    } else {
        source->secondaryActivate(pos.x(), pos.y());
    }
}

void YaoShuSystemTray::openContextMenu(const QString &service, QPoint pos, QQuickItem *trayItem)
{
    auto *source = StatusNotifierItemHost::self()->itemForService(service);
    if (!source) {
        qCWarning(SYSTEM_TRAY) << "openContextMenu: Could not find item for service" << service;
        return;
    }

    connect(
        source,
        &StatusNotifierItemSource::contextMenuReady,
        this,
        [this, pos, trayItem = QPointer<QQuickItem>{trayItem}](QMenu *menu) {
            if (!menu || menu->isEmpty()) {
                return;
            }
            KAcceleratorManager::manage(menu);
            if (KWindowSystem::isPlatformWayland() && trayItem) {
                showTrayMenuWayland(menu, trayItem, location());
            } else {
                menu->popup(pos);
            }
        },
        Qt::SingleShotConnection);

    if (KWindowSystem::isPlatformWayland()) {
        QWindow *window = trayItem ? trayItem->window() : nullptr;
        auto tokenFuture = KWaylandExtras::xdgActivationToken(window, {});
        tokenFuture.then(source, [source, pos](const QString &token) {
            source->provideXdgActivationToken(token);
            source->contextMenu(pos.x(), pos.y());
        });
    } else {
        source->contextMenu(pos.x(), pos.y());
    }
}

void YaoShuSystemTray::scroll(const QString &service, int delta, const QString &direction)
{
    auto *source = StatusNotifierItemHost::self()->itemForService(service);
    if (!source) {
        qCWarning(SYSTEM_TRAY) << "scroll: Could not find item for service" << service;
        return;
    }

    source->scroll(delta, direction);
}

K_PLUGIN_CLASS_WITH_JSON(YaoShuSystemTray, "metadata.json")

#include "moc_yaoshusystemtray.cpp"
#include "yaoshusystemtray.moc"
