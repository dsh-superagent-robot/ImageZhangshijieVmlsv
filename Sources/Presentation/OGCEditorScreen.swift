// Architecture: MVIStateMachine
// Layer: Presentation

import SwiftUI

struct OGCEditorScreen: View {
    @Environment(\.dismiss) private var ogcDismiss
    @State private var ogcSaving = false
    @State private var ogcError: String?
    @State private var ogcConfirmingRemoval = false
    let ogcRecord: OGCRecord
    let ogcApply: (OGCChange) async throws -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(ogcRecord.ogcFormattedTitle)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)

                    VStack(alignment: .leading, spacing: 10) {
                        OGCEditorInfoRow(ogcLabel: "记录时长", ogcValue: ogcRecord.ogcFormattedDuration)
                        OGCEditorInfoRow(ogcLabel: "气压采样", ogcValue: "\(ogcRecord.ogcPressureData.count) 个点")
                        OGCEditorInfoRow(ogcLabel: "海拔采样", ogcValue: "\(ogcRecord.ogcAltitudeData.count) 个点")
                        if let ogcPressure = ogcRecord.ogcPressureData.last {
                            OGCEditorInfoRow(ogcLabel: "最近气压", ogcValue: String(format: "%.1f hPa", ogcPressure))
                        }
                        if let ogcAltitude = ogcRecord.ogcAltitudeData.last {
                            OGCEditorInfoRow(ogcLabel: "最近相对海拔", ogcValue: String(format: "%.2f m", ogcAltitude))
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(OGCTheme.ogcPanel)
                    )

                    if let ogcError {
                        Text(ogcError)
                            .font(.system(size: 13))
                            .foregroundStyle(.red)
                    }

                    Button(role: .destructive) {
                        ogcConfirmingRemoval = true
                    } label: {
                        Text(OGCCopy.ogcDelete)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color.red.opacity(0.8))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .disabled(ogcSaving)
                }
                .padding(20)
            }
            .background(OGCTheme.ogcBackground.ignoresSafeArea())
            .navigationTitle(OGCCopy.ogcRecordDetail)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(OGCTheme.ogcBackground, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { ogcDismiss() }
                        .foregroundStyle(.white)
                }
            }
            .interactiveDismissDisabled(ogcSaving)
            .confirmationDialog("删除此记录？", isPresented: $ogcConfirmingRemoval, titleVisibility: .visible) {
                Button(OGCCopy.ogcDelete, role: .destructive) {
                    ogcSubmit(.ogcDelete(ogcRecord.ogcID))
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func ogcSubmit(_ ogcChange: OGCChange) {
        guard !ogcSaving else { return }
        ogcSaving = true
        ogcError = nil
        Task { @MainActor in
            defer { ogcSaving = false }
            do {
                try await ogcApply(ogcChange)
                ogcDismiss()
            } catch {
                ogcError = error.localizedDescription
            }
        }
    }
}

private struct OGCEditorInfoRow: View {
    let ogcLabel: String
    let ogcValue: String

    var body: some View {
        HStack {
            Text(ogcLabel)
                .font(.system(size: 14))
                .foregroundStyle(OGCTheme.ogcMuted)
            Spacer()
            Text(ogcValue)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
        }
    }
}
