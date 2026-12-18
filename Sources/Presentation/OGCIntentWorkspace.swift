// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCIntentWorkspace: View {
    @EnvironmentObject private var ogcModel: OGCApplicationModel
    @State private var ogcPhase = OGCWorkspacePhase.ogcWaiting
    @State private var ogcNotice: String?
    @State private var ogcEditing: OGCRecord?
    let ogcGoBack: () -> Void

    private var ogcRows: [OGCRecord] {
        ogcPhase.ogcSnapshot?.ogcRecords ?? []
    }

    private var ogcBusy: Bool { ogcPhase.ogcBusy }

    var body: some View {
        VStack(spacing: 0) {
            OGCNavigationHeader(ogcTitle: OGCCopy.ogcHistoryTitle, ogcBack: ogcGoBack)
            Group {
                switch ogcPhase {
                case .ogcWaiting, .ogcLoading:
                    ProgressView(OGCCopy.ogcLoading)
                        .tint(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .ogcLoadFailed(let ogcError, let ogcPrevious):
                    VStack(spacing: 16) {
                        Text(ogcError)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                        Button(OGCCopy.ogcRetry) {
                            Task { await ogcReload() }
                        }
                        .buttonStyle(.borderedProminent)
                        if ogcPrevious != nil {
                            Text("已保留上次读取的记录")
                                .font(.system(size: 13))
                                .foregroundStyle(OGCTheme.ogcMuted)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                default:
                    if ogcRows.isEmpty {
                        VStack(spacing: 14) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 46, weight: .light))
                                .foregroundStyle(OGCTheme.ogcMuted)
                            Text(OGCCopy.ogcNoRecords)
                                .font(.system(size: 16))
                                .foregroundStyle(OGCTheme.ogcMuted)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List {
                            if let ogcNotice {
                                Text(ogcNotice)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.red)
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                            }
                            ForEach(ogcRows) { ogcRecord in
                                Button {
                                    ogcEditing = ogcRecord
                                } label: {
                                    OGCHistoryRow(ogcRecord: ogcRecord)
                                }
                                .buttonStyle(.plain)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 0, leading: 30, bottom: 0, trailing: 30))
                                .frame(height: 92)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        Task { await ogcDelete(ogcRecord) }
                                    } label: {
                                        Label(OGCCopy.ogcDelete, systemImage: "trash")
                                    }
                                }
                                .disabled(ogcBusy)
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                        .background(OGCTheme.ogcBackground)
                    }
                }
            }
        }
        .background(OGCTheme.ogcBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task { await ogcReload() }
        .refreshable { await ogcReload() }
        .sheet(item: $ogcEditing) { ogcRecord in
            OGCEditorScreen(ogcRecord: ogcRecord) { ogcChange in
                try await ogcApply(ogcChange)
            }
            .environmentObject(ogcModel)
        }
    }

    private func ogcReload() async {
        guard !ogcBusy else { return }
        let ogcPrevious = ogcPhase.ogcSnapshot
        ogcPhase = .ogcLoading
        ogcNotice = nil
        do {
            let ogcSnapshot = try await ogcModel.ogcFeature.ogcLoad()
            ogcPhase = .ogcReady(ogcSnapshot)
        } catch {
            let ogcDescription = error.localizedDescription
            ogcPhase = .ogcLoadFailed(ogcDescription, ogcPrevious: ogcPrevious)
            if ogcPrevious != nil {
                ogcNotice = "\(OGCCopy.ogcSensorErrorLoad)\(ogcDescription)"
            }
        }
    }

    private func ogcDelete(_ ogcRecord: OGCRecord) async {
        guard !ogcBusy, let ogcBase = ogcPhase.ogcSnapshot else { return }
        ogcPhase = .ogcWriting(ogcBase)
        do {
            let ogcSnapshot = try await ogcModel.ogcFeature.ogcChange(.ogcDelete(ogcRecord.ogcID))
            ogcPhase = .ogcReady(ogcSnapshot)
            ogcNotice = nil
        } catch {
            ogcPhase = .ogcReady(ogcBase)
            ogcNotice = "\(OGCCopy.ogcSensorErrorSave)\(error.localizedDescription)"
        }
    }

    private func ogcApply(_ ogcChange: OGCChange) async throws {
        guard !ogcBusy else { throw OGCAppError.ogcBusy }
        guard let ogcBase = ogcPhase.ogcSnapshot else { throw OGCAppError.ogcBusy }
        ogcPhase = .ogcWriting(ogcBase)
        do {
            let ogcSnapshot = try await ogcModel.ogcFeature.ogcChange(ogcChange)
            ogcPhase = .ogcReady(ogcSnapshot)
        } catch {
            ogcPhase = .ogcReady(ogcBase)
            throw error
        }
    }
}

private struct OGCHistoryRow: View {
    let ogcRecord: OGCRecord

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "gauge.with.dots.needle.67percent")
                .font(.system(size: 26, weight: .regular))
                .foregroundStyle(.white)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 6) {
                Text(ogcRecord.ogcFormattedTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text("时长 \(ogcRecord.ogcFormattedDuration) · 气压 \(ogcRecord.ogcPressureData.count) 点 · 海拔 \(ogcRecord.ogcAltitudeData.count) 点")
                    .font(.system(size: 12))
                    .foregroundStyle(OGCTheme.ogcMuted)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(OGCTheme.ogcMuted)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

struct OGCNavigationHeader: View {
    let ogcTitle: String
    let ogcBack: () -> Void

    var body: some View {
        ZStack {
            Text(ogcTitle)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
            HStack {
                Button(action: ogcBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(OGCCopy.ogcBack)
                .accessibilityIdentifier("nav_back")
                Spacer()
            }
        }
        .frame(height: 52)
        .padding(.horizontal, 4)
        .background(OGCTheme.ogcBackground)
    }
}
