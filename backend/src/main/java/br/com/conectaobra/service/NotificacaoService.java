package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.Notificacao;
import br.com.conectaobra.domain.entity.SolicitacaoServico;
import br.com.conectaobra.domain.entity.Usuario;
import br.com.conectaobra.domain.enums.TipoNotificacao;
import br.com.conectaobra.dto.NotificacaoResponse;
import br.com.conectaobra.repository.NotificacaoRepository;
import br.com.conectaobra.repository.UsuarioRepository;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;

@Service
public class NotificacaoService {

    private final NotificacaoRepository notificacaoRepository;
    private final UsuarioRepository usuarioRepository;

    public NotificacaoService(
            NotificacaoRepository notificacaoRepository,
            UsuarioRepository usuarioRepository
    ) {
        this.notificacaoRepository = notificacaoRepository;
        this.usuarioRepository = usuarioRepository;
    }

    // Criar uma notificação para outro usuário.
    @Transactional
    public Notificacao criar(
            Usuario destinatario,
            SolicitacaoServico solicitacao,
            TipoNotificacao tipo,
            String titulo,
            String mensagem
    ) {
        Notificacao notificacao = new Notificacao(
                destinatario,
                solicitacao,
                tipo,
                titulo,
                mensagem
        );

        return notificacaoRepository.save(notificacao);
    }

    // Listar notificações do usuário autenticado.
    @Transactional(readOnly = true)
    public Page<NotificacaoResponse> listar(
            UUID usuarioId,
            Pageable pageable
    ) {
        validarUsuario(usuarioId);

        if (pageable.getPageSize() > 50) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "O limite máximo é de 50 notificações por página."
            );
        }

        return notificacaoRepository
                .findByDestinatario_IdOrderByCriadaEmDesc(
                        usuarioId,
                        pageable
                )
                .map(this::converter);
    }

    // Contar notificações não lidas.
    @Transactional(readOnly = true)
    public long contarNaoLidas(UUID usuarioId) {
        validarUsuario(usuarioId);

        return notificacaoRepository
                .countByDestinatario_IdAndLidaFalse(usuarioId);
    }

    // Marcar uma notificação como lida.
    @Transactional
    public NotificacaoResponse marcarComoLida(
            UUID usuarioId,
            UUID notificacaoId
    ) {
        validarUsuario(usuarioId);

        Notificacao notificacao = notificacaoRepository
                .findByIdAndDestinatario_Id(
                        notificacaoId,
                        usuarioId
                )
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Notificação não encontrada."
                ));

        notificacao.marcarComoLida();

        return converter(
                notificacaoRepository.save(notificacao)
        );
    }

    // Marcar todas as notificações como lidas.
    @Transactional
    public void marcarTodasComoLidas(UUID usuarioId) {
        validarUsuario(usuarioId);

        List<Notificacao> notificacoes =
                notificacaoRepository
                        .findByDestinatario_IdAndLidaFalse(usuarioId);

        notificacoes.forEach(Notificacao::marcarComoLida);

        notificacaoRepository.saveAll(notificacoes);
    }

    private Usuario validarUsuario(UUID usuarioId) {
        Usuario usuario = usuarioRepository.findById(usuarioId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Usuário não encontrado."
                ));

        if (!Boolean.TRUE.equals(usuario.getAtivo())) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Sua conta está inativa."
            );
        }

        return usuario;
    }

    private NotificacaoResponse converter(Notificacao notificacao) {
        return new NotificacaoResponse(
                notificacao.getId(),
                notificacao.getSolicitacao().getId(),
                notificacao.getTipo(),
                notificacao.getTitulo(),
                notificacao.getMensagem(),
                notificacao.getLida(),
                notificacao.getCriadaEm(),
                notificacao.getLidaEm()
        );
    }
}