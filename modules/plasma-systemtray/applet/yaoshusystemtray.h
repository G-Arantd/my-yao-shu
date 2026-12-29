/*
    SPDX-FileCopyrightText: 2026 G-Arantd (my-yao-shu)
    SPDX-FileCopyrightText: 2015 Marco Martin <mart@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include <QAbstractListModel>
#include <QList>
#include <QPoint>
#include <QPointer>
#include <QString>

#include <Plasma/Containment>

class QQuickItem;
class StatusNotifierItemSource;

class YaoShuTrayModel : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)
    Q_PROPERTY(bool hasAttention READ hasAttention NOTIFY attentionChanged)

public:
    enum Roles {
        ServiceRole = Qt::UserRole + 1,
        ItemIdRole,
        TitleRole,
        ToolTipTitleRole,
        ToolTipSubTitleRole,
        IconRole,
        IconNameRole,
        CategoryRole,
        StatusRole,
        NeedsAttentionRole,
        ItemIsMenuRole,
    };
    Q_ENUM(Roles)

    explicit YaoShuTrayModel(QObject *parent = nullptr);
    ~YaoShuTrayModel() override = default;

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    bool hasAttention() const;

Q_SIGNALS:
    void countChanged();
    void attentionChanged();

private Q_SLOTS:
    void onItemAdded(const QString &service);
    void onItemRemoved(const QString &service);

private:
    void attachSource(const QString &service);
    void updateAttentionState();

    QList<QString> m_services;
    bool m_hasAttention = false;
};

class YaoShuSystemTray : public Plasma::Containment
{
    Q_OBJECT
    Q_PROPERTY(QAbstractItemModel *itemsModel READ itemsModel CONSTANT)
    Q_PROPERTY(int itemCount READ itemCount NOTIFY itemCountChanged)
    Q_PROPERTY(bool hasAttention READ hasAttention NOTIFY hasAttentionChanged)

public:
    YaoShuSystemTray(QObject *parent, const KPluginMetaData &data, const QVariantList &args);
    ~YaoShuSystemTray() override = default;

    void init() override;

    QAbstractItemModel *itemsModel() const;
    int itemCount() const;
    bool hasAttention() const;

    Q_INVOKABLE void attachBackgroundServices(QQuickItem *hiddenParent);
    Q_INVOKABLE void activate(const QString &service, QPoint pos, QQuickItem *trayItem);
    Q_INVOKABLE void secondaryActivate(const QString &service, QPoint pos);
    Q_INVOKABLE void openContextMenu(const QString &service, QPoint pos, QQuickItem *trayItem);
    Q_INVOKABLE void scroll(const QString &service, int delta, const QString &direction);

Q_SIGNALS:
    void itemCountChanged();
    void hasAttentionChanged();

private:
    void ensureBackgroundServices();
    void attachChildApplet(Plasma::Applet *applet);

    YaoShuTrayModel *m_model = nullptr;
    QPointer<QQuickItem> m_hiddenServicesParent;
    bool m_servicesEnsured = false;
};
