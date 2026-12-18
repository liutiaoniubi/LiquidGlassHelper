import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ContentView: View {
    @ObservedObject var model: AppModel
    @State private var showFolderPicker = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        header
                        statusCard
                        qqCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 32)
                }
                .refreshable {
                    await model.bootstrap(force: true)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .fileImporter(
                isPresented: $showFolderPicker,
                allowedContentTypes: [.folder],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    Task { await model.selectCarrier(url) }
                }
            }
            .task {
                if model.phase == .checking && !model.busy {
                    await model.bootstrap()
                }
            }
            .onChange(of: model.phase) { _, newPhase in
                // 授权卡片已移除：需要文件夹凭证时直接弹出系统选择器，底层授权逻辑不变
                if newPhase == .needsCarrier {
                    showFolderPicker = true
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image("AppIconBrand")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: Color.blue.opacity(0.22), radius: 9, y: 4)

            VStack(alignment: .leading, spacing: 3) {
                Text(L("液态玻璃助手"))
                    .font(.system(size: 25, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(L("一键开启微信、QQ 等液态玻璃界面"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Button {
                Task { await model.bootstrap(force: true) }
            } label: {
                Group {
                    if model.busy && model.phase != .ready {
                        ProgressView()
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 15, weight: .semibold))
                    }
                }
                .frame(width: 38, height: 38)
                .background(Color(.secondarySystemGroupedBackground), in: Circle())
                .overlay(Circle().stroke(Color.primary.opacity(0.06), lineWidth: 1))
            }
            .disabled(model.busy)
            .accessibilityLabel(L("重新检测"))
        }
        .padding(.top, 4)
    }

    // MARK: - 主开关卡片

    private var statusCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image("AppIconWeChat")
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: 46, height: 46)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(L("微信"))
                        .font(.headline)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 8, height: 8)
                        Text(statusText)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 8)

                if model.phase == .checking || (model.phase == .ready && model.busy) {
                    ProgressView()
                        .frame(width: 52)
                } else {
                    Toggle("", isOn: Binding(
                        get: { model.switchOn },
                        set: { newValue in
                            Task { await model.setSwitch(newValue) }
                        }
                    ))
                    .labelsHidden()
                    .tint(Color.accentColor)
                    .scaleEffect(1.08)
                    .disabled(!model.canToggle)
                    .accessibilityLabel(L("微信液态玻璃开关"))
                }
            }

            if let notice = model.notice {
                Divider()
                    .padding(.vertical, 14)
                Label(notice, systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if model.exptDirectories.count > 1 && model.phase == .ready {
                Divider()
                    .padding(.vertical, 14)
                HStack(spacing: 10) {
                    Label(L("微信账号"), systemImage: "person.2")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    Menu {
                        ForEach(model.accounts) { account in
                            Button {
                                Task { await model.selectDirectory(account.directory) }
                            } label: {
                                if account.directory == model.selectedDirectory {
                                    Label(menuTitle(for: account), systemImage: "checkmark")
                                } else {
                                    Text(menuTitle(for: account))
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(accountTitle)
                                .lineLimit(1)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                        }
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(.tertiarySystemFill), in: Capsule())
                    }
                    .disabled(model.busy)
                }
                if let info = model.accountInfo(for: model.selectedDirectory),
                   !info.detail.isEmpty {
                    Text(info.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.top, 2)
                }
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: - QQ 开关卡片

    private var qqCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image("AppIconQQ")
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: 46, height: 46)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("QQ")
                        .font(.headline)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(qqStatusColor)
                            .frame(width: 8, height: 8)
                        Text(model.qq.status)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 8)

                if model.busy && !model.qq.loaded {
                    ProgressView()
                        .frame(width: 52)
                } else {
                    Toggle("", isOn: Binding(
                        get: { model.qq.on },
                        set: { newValue in
                            Task { await model.setQQSwitch(newValue) }
                        }
                    ))
                    .labelsHidden()
                    .tint(Color.accentColor)
                    .scaleEffect(1.08)
                    .disabled(!model.canToggleQQ)
                    .accessibilityLabel(L("QQ 液态玻璃开关"))
                }
            }

            if let notice = model.qq.notice {
                Divider()
                    .padding(.vertical, 14)
                Label(notice, systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let message = model.qq.errorMessage {
                Divider()
                    .padding(.vertical, 14)
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if model.qq.available && !model.qq.selectedAccount.isEmpty {
                Divider()
                    .padding(.vertical, 14)
                HStack(spacing: 10) {
                    Label(L("QQ 账号"), systemImage: "person.2")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    if model.qq.accounts.count > 1 {
                        Menu {
                            ForEach(model.qq.accounts) { account in
                                Button {
                                    Task { await model.selectQQAccount(account.uin) }
                                } label: {
                                    if account.uin == model.qq.selectedAccount {
                                        Label(qqMenuTitle(for: account), systemImage: "checkmark")
                                    } else {
                                        Text(qqMenuTitle(for: account))
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(qqAccountTitle)
                                    .lineLimit(1)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption2)
                            }
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color(.tertiarySystemFill), in: Capsule())
                        }
                        .disabled(model.busy)
                    } else {
                        Text(qqAccountTitle)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color(.tertiarySystemFill), in: Capsule())
                    }
                }
                if let info = model.qqAccountInfo(for: model.qq.selectedAccount),
                   !info.detail.isEmpty {
                    Text(info.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.top, 2)
                }
                Text(L("需使用标准模式与默认主题，仅底部导航栏生效"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 2)
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: - 样式辅助

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(Color(.secondarySystemGroupedBackground))
            .shadow(color: Color.black.opacity(0.05), radius: 12, y: 5)
    }

    private var statusText: String {
        switch model.phase {
        case .checking:
            return L("正在检测…")
        case .needsCarrier:
            return L("需要选择访问文件夹")
        case .failed:
            return L("暂时不可用")
        case .ready:
            guard model.switchLoaded else { return L("正在读取…") }
            return model.switchOn ? L("已开启") : L("未开启")
        }
    }

    private var statusColor: Color {
        switch model.phase {
        case .checking:
            return .gray
        case .needsCarrier:
            return .orange
        case .failed:
            return .red
        case .ready:
            return model.switchOn ? .green : .secondary
        }
    }

    private var qqStatusColor: Color {
        if !model.qq.available {
            return .gray
        }
        return model.qq.on ? .green : .secondary
    }

    private var accountTitle: String {
        if let info = model.accountInfo(for: model.selectedDirectory) {
            return info.label
        }
        return L("选择账号")
    }

    private var qqAccountTitle: String {
        if let info = model.qqAccountInfo(for: model.qq.selectedAccount) {
            return info.label
        }
        return model.qq.selectedAccount
    }

    private func qqMenuTitle(for account: AppModel.QQAccount) -> String {
        if !account.nickname.isEmpty && account.nickname != account.uin {
            return "\(account.nickname)（\(account.uin)）"
        }
        return account.label
    }

    private func menuTitle(for account: AppModel.AccountInfo) -> String {
        if !account.nickname.isEmpty && !account.wechatId.isEmpty && account.nickname != account.wechatId {
            return "\(account.nickname)（\(account.wechatId)）"
        }
        return account.label
    }
}
