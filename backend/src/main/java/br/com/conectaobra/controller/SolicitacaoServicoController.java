package br.com.conectaobra.controller;

import br.com.conectaobra.dto.CriarSolicitacaoRequest;
import br.com.conectaobra.dto.SolicitacaoResponse;
import br.com.conectaobra.service.SolicitacaoServicoService;

import br.com.conectaobra.dto.HistoricoSolicitacaoResponse;
import java.util.List;

import br.com.conectaobra.dto.AnexoSolicitacaoResponse;

import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;

import org.springframework.web.multipart.MultipartFile;

import jakarta.validation.Valid;

import br.com.conectaobra.dto.AtualizarStatusSolicitacaoRequest;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.web.PageableDefault;

import br.com.conectaobra.dto.CancelarSolicitacaoRequest;

import java.util.UUID;

@RestController
@RequestMapping("/api/solicitacoes")
public class SolicitacaoServicoController {

    private final SolicitacaoServicoService solicitacaoService;

    public SolicitacaoServicoController(
            SolicitacaoServicoService solicitacaoService) {
        this.solicitacaoService = solicitacaoService;
    }

    @PostMapping
    public ResponseEntity<SolicitacaoResponse> criar(
            @Valid @RequestBody CriarSolicitacaoRequest request,
            @AuthenticationPrincipal Jwt jwt) {

        UUID clienteId = UUID.fromString(jwt.getSubject());

        SolicitacaoResponse resposta =
                solicitacaoService.criar(clienteId, request);

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(resposta);
    }

    @GetMapping("/minhas")
    public ResponseEntity<Page<SolicitacaoResponse>> listarMinhas(
            @AuthenticationPrincipal Jwt jwt,

            @PageableDefault(
                    size = 10,
                    sort = "criadaEm",
                    direction = Sort.Direction.DESC
            )
            Pageable pageable) {

        UUID clienteId = UUID.fromString(jwt.getSubject());

        Page<SolicitacaoResponse> resposta =
                solicitacaoService.listarMinhas(
                        clienteId,
                        pageable
                );

        return ResponseEntity.ok(resposta);
    }

    @GetMapping("/recebidas")
    public ResponseEntity<Page<SolicitacaoResponse>> listarRecebidas(
            @AuthenticationPrincipal Jwt jwt,

            @PageableDefault(
                    size = 10,
                    sort = "criadaEm",
                    direction = Sort.Direction.DESC
            )
            Pageable pageable) {

        UUID profissionalId = UUID.fromString(jwt.getSubject());

        Page<SolicitacaoResponse> resposta =
                solicitacaoService.listarRecebidas(
                        profissionalId,
                        pageable
                );

        return ResponseEntity.ok(resposta);
    }

    @PatchMapping("/{id}/status")
    public ResponseEntity<SolicitacaoResponse> decidir(
            @PathVariable UUID id,

            @Valid @RequestBody AtualizarStatusSolicitacaoRequest request,

            @AuthenticationPrincipal Jwt jwt) {

        UUID profissionalId = UUID.fromString(jwt.getSubject());

        SolicitacaoResponse resposta = solicitacaoService.atualizarStatus(
            profissionalId,
            id,
            request
        );
        return ResponseEntity.ok(resposta);
    }

    @PostMapping("/{id}/confirmar-conclusao")
    public ResponseEntity<SolicitacaoResponse> confirmarConclusao(
            @PathVariable UUID id,
            @AuthenticationPrincipal Jwt jwt) {

        UUID clienteId = UUID.fromString(jwt.getSubject());

        SolicitacaoResponse resposta =
                solicitacaoService.confirmarConclusao(
                        clienteId,
                        id
                );

        return ResponseEntity.ok(resposta);
    }

    @GetMapping("/{id}/historico")
    public ResponseEntity<List<HistoricoSolicitacaoResponse>> listarHistorico(
            @PathVariable UUID id,
            @AuthenticationPrincipal Jwt jwt) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        List<HistoricoSolicitacaoResponse> resposta =
                solicitacaoService.listarHistorico(usuarioId, id);

        return ResponseEntity.ok(resposta);
    }

    @GetMapping("/{id}")
    public ResponseEntity<SolicitacaoResponse> obterDetalhe(
            @PathVariable UUID id,
            @AuthenticationPrincipal Jwt jwt) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        SolicitacaoResponse resposta =
                solicitacaoService.obterDetalhe(
                        usuarioId,
                        id
                );

        return ResponseEntity.ok(resposta);
    }

    @PostMapping(
        value = "/{id}/anexos",
        consumes = MediaType.MULTIPART_FORM_DATA_VALUE
    )
    public ResponseEntity<AnexoSolicitacaoResponse> anexar(
            @PathVariable UUID id,
            @AuthenticationPrincipal Jwt jwt,
            @RequestParam("arquivo") MultipartFile arquivo) {

        UUID clienteId = UUID.fromString(jwt.getSubject());

        AnexoSolicitacaoResponse resposta =
                solicitacaoService.anexar(
                        clienteId,
                        id,
                        arquivo
                );

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(resposta);
    }

    @GetMapping("/{id}/anexos")
    public ResponseEntity<List<AnexoSolicitacaoResponse>> listarAnexos(
            @PathVariable UUID id,
            @AuthenticationPrincipal Jwt jwt) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        List<AnexoSolicitacaoResponse> resposta =
                solicitacaoService.listarAnexos(
                        usuarioId,
                        id
                );

        return ResponseEntity.ok(resposta);
    }

    @GetMapping("/{id}/anexos/{anexoId}/arquivo")
    public ResponseEntity<byte[]> obterArquivo(
            @PathVariable UUID id,
            @PathVariable UUID anexoId,
            @AuthenticationPrincipal Jwt jwt) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        SolicitacaoServicoService.ArquivoAnexo arquivo =
                solicitacaoService.obterArquivo(
                        usuarioId,
                        id,
                        anexoId
                );

        return ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(
                        arquivo.tipoMime()
                ))
                .header(
                        HttpHeaders.CONTENT_DISPOSITION,
                        ContentDisposition.inline()
                                .filename(arquivo.nomeArquivo())
                                .build()
                                .toString()
                )
                .header(HttpHeaders.CACHE_CONTROL, "no-store")
                .header("X-Content-Type-Options", "nosniff")
                .body(arquivo.conteudo());
    }

    @PatchMapping("/{id}/cancelar")
        public ResponseEntity<SolicitacaoResponse> cancelar(
                @PathVariable UUID id,

                @Valid @RequestBody CancelarSolicitacaoRequest request,

                @AuthenticationPrincipal Jwt jwt) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        SolicitacaoResponse resposta =
                solicitacaoService.cancelar(
                        usuarioId,
                        id,
                        request
                );

        return ResponseEntity.ok(resposta);
        }
}