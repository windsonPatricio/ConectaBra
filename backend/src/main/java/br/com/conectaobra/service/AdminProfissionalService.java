
package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.HistoricoSituacaoProfissional;
import br.com.conectaobra.domain.entity.PerfilProfissional;
import br.com.conectaobra.domain.entity.Usuario;
import br.com.conectaobra.domain.enums.SituacaoProfissional;
import br.com.conectaobra.domain.enums.TipoUsuario;

import br.com.conectaobra.dto.AdminProfissionalResponse;
import br.com.conectaobra.dto.HistoricoSituacaoProfissionalResponse;

import br.com.conectaobra.repository.HistoricoSituacaoProfissionalRepository;
import br.com.conectaobra.repository.PerfilProfissionalRepository;
import br.com.conectaobra.repository.UsuarioRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;

@Service
@Transactional(readOnly = true)
public class AdminProfissionalService {

    private final PerfilProfissionalRepository perfilRepository;
    private final UsuarioRepository usuarioRepository;
    private final HistoricoSituacaoProfissionalRepository historicoRepository;

    public AdminProfissionalService(
            PerfilProfissionalRepository perfilRepository,
            UsuarioRepository usuarioRepository,
            HistoricoSituacaoProfissionalRepository historicoRepository) {

        this.perfilRepository = perfilRepository;
        this.usuarioRepository = usuarioRepository;
        this.historicoRepository = historicoRepository;
    }

    // LISTAR PROFISSIONAIS PENDENTES
    public List<AdminProfissionalResponse> listarPendentes() {

        return perfilRepository
                .findBySituacaoOrderByCriadoEmAsc(
                        SituacaoProfissional.PENDENTE
                )
                .stream()
                .map(this::converter)
                .toList();
    }


    // LISTAR TODOS OS PROFISSIONAIS
    public List<AdminProfissionalResponse> listarTodos() {

        return perfilRepository
                .findAll()
                .stream()
                .map(this::converter)
                .toList();
    }


    // APROVAR, SUSPENDER OU REATIVAR PROFISSIONAL
    @Transactional
    public AdminProfissionalResponse alterarSituacao(
            UUID perfilId,
            SituacaoProfissional novaSituacao,
            UUID administradorId,
            String motivo) {

        // Validar situação solicitada
        if (novaSituacao == null ||
                novaSituacao == SituacaoProfissional.PENDENTE) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "A situação deve ser ATIVO ou SUSPENSO."
            );
        }

        // Validar administrador no banco
        Usuario administrador = usuarioRepository
                .findById(administradorId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Administrador não encontrado."
                ));

        if (administrador.getTipo() != TipoUsuario.ADMIN ||
                !Boolean.TRUE.equals(administrador.getAtivo())) {

            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Usuário não possui autorização administrativa."
            );
        }

        // Buscar perfil profissional
        PerfilProfissional perfil = perfilRepository
                .findById(perfilId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Perfil profissional não encontrado."
                ));

        SituacaoProfissional situacaoAnterior =
                perfil.getSituacao();

        // Impedir atualização sem mudança real
        if (situacaoAnterior == novaSituacao) {

            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "O profissional já possui essa situação."
            );
        }

        // Atualizar situação
        perfil.setSituacao(novaSituacao);

        perfilRepository.save(perfil);

        // Preparar motivo
        String motivoNormalizado =
                motivo == null || motivo.isBlank()
                        ? null
                        : motivo.trim();

        // Registrar auditoria
        HistoricoSituacaoProfissional historico =
                new HistoricoSituacaoProfissional(
                        perfil,
                        situacaoAnterior,
                        novaSituacao,
                        administrador,
                        motivoNormalizado
                );

        historicoRepository.save(historico);

        return converter(perfil);
    }

    // CONSULTAR HISTÓRICO DE UM PROFISSIONAL
    public List<HistoricoSituacaoProfissionalResponse> listarHistorico(
            UUID perfilId) {

        if (!perfilRepository.existsById(perfilId)) {

            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Perfil profissional não encontrado."
            );
        }

        return historicoRepository
                .findByPerfilProfissional_IdOrderByCriadoEmDesc(perfilId)
                .stream()
                .map(this::converterHistorico)
                .toList();
    }

    // CONVERTER PERFIL
    private AdminProfissionalResponse converter(
            PerfilProfissional perfil) {

        return new AdminProfissionalResponse(
                perfil.getId(),
                perfil.getUsuario().getId(),
                perfil.getUsuario().getNome(),
                perfil.getUsuario().getEmail(),
                perfil.getDescricao(),
                perfil.getWhatsappE164(),
                perfil.getMunicipio(),
                perfil.getUf(),
                perfil.getFotoUrl(),
                perfil.getSituacao(),
                perfil.getCriadoEm()
        );
    }

    // CONVERTER HISTÓRICO
    private HistoricoSituacaoProfissionalResponse converterHistorico(
            HistoricoSituacaoProfissional historico) {

        return new HistoricoSituacaoProfissionalResponse(
                historico.getId(),
                historico.getPerfilProfissional().getId(),
                historico.getSituacaoAnterior(),
                historico.getSituacaoNova(),
                historico.getAdministrador().getId(),
                historico.getAdministrador().getNome(),
                historico.getMotivo(),
                historico.getCriadoEm()
        );
    }
}
