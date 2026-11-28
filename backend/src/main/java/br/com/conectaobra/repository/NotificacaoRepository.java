package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.Notificacao;
import java.util.List;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface NotificacaoRepository
        extends JpaRepository<Notificacao, UUID> {

    Page<Notificacao> findByDestinatario_IdOrderByCriadaEmDesc(
            UUID destinatarioId,
            Pageable pageable
    );

    long countByDestinatario_IdAndLidaFalse(
            UUID destinatarioId
    );

    Optional<Notificacao> findByIdAndDestinatario_Id(
            UUID id,
            UUID destinatarioId
    );

    List<Notificacao> findByDestinatario_IdAndLidaFalse(
            UUID destinatarioId
    );
}