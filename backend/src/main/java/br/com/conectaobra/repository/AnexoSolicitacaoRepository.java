package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.AnexoSolicitacao;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface AnexoSolicitacaoRepository
        extends JpaRepository<AnexoSolicitacao, UUID> {

    List<AnexoSolicitacao> findBySolicitacao_IdOrderByCriadoEmAsc(
            UUID solicitacaoId
    );
    Optional<AnexoSolicitacao> findByIdAndSolicitacao_Id(
        UUID anexoId,
        UUID solicitacaoId
        );

}

