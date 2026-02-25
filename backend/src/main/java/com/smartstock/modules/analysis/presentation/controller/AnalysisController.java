package com.smartstock.modules.analysis.presentation.controller;

import com.smartstock.common.dto.ApiResponse;
import com.smartstock.modules.analysis.application.dto.AnalysisDto;
import com.smartstock.modules.analysis.application.dto.AnalysisRequest;
import com.smartstock.modules.analysis.application.usecase.AIAnalysisService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.data.domain.Page;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/v1/analysis")
@Tag(name = "AI Analysis", description = "AI-powered stock analysis")
@SecurityRequirement(name = "bearerAuth")
public class AnalysisController {

    private final AIAnalysisService analysisService;
    public AnalysisController(AIAnalysisService analysisService) {
        this.analysisService = analysisService;
    }

    @PostMapping
    @Operation(summary = "Request AI analysis for a stock")
    public ResponseEntity<ApiResponse<AnalysisDto>> analyzeStock(
            @Valid @RequestBody AnalysisRequest request,
            Authentication authentication
    ) {
        AnalysisDto analysis = analysisService.analyzeStock(request, authentication.getName());
        return ResponseEntity.ok(ApiResponse.success(analysis, "Analysis completed"));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Get analysis by ID")
    public ResponseEntity<ApiResponse<AnalysisDto>> getAnalysis(@PathVariable UUID id) {
        AnalysisDto analysis = analysisService.getAnalysisById(id);
        return ResponseEntity.ok(ApiResponse.success(analysis));
    }

    @GetMapping("/my")
    @Operation(summary = "Get user's analysis history")
    public ResponseEntity<ApiResponse<Page<AnalysisDto>>> getMyAnalyses(
            Authentication authentication,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size
    ) {
        Page<AnalysisDto> analyses = analysisService.getUserAnalyses(
                authentication.getName(), page, size);
        return ResponseEntity.ok(ApiResponse.success(analyses));
    }
}
