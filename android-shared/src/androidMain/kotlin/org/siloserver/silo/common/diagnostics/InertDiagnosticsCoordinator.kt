package org.siloserver.silo.common.diagnostics

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow

object InertDiagnosticsCoordinator : DiagnosticsCoordinator {
    override val state: StateFlow<DiagnosticsUiState> = MutableStateFlow(DiagnosticsUiState())

    override fun start() = Unit
    override suspend fun refresh() = Unit
    override suspend fun setConsent(mode: DiagnosticsConsentMode, expectedNoticeVersion: Int?) = Unit
    override suspend fun setDestination(destinationKind: DiagnosticsDestinationKind) = Unit
    override suspend fun setDebugLogging(enabled: Boolean) = Unit
    override suspend fun captureNow(): String? = null
    override suspend fun startTimedCapture() = Unit
    override suspend fun stopTimedCapture(): String? = null
    override suspend fun cancelTimedCapture() = Unit
    override suspend fun upload(reportId: String, expectedNoticeVersion: Int?) =
        DiagnosticsUploadDecision.KeptInvalid
    override suspend fun delete(reportId: String) = false
    override suspend fun decline(reportId: String) = Unit
}
