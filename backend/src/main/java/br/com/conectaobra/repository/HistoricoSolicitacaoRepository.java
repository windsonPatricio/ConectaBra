package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.HistoricoSolicitacao;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface HistoricoSolicitacaoRepository
        extends JpaRepository<HistoricoSolicitacao, UUID> {

    List<HistoricoSolicitacao> findBySolicitacao_IdOrderByCriadoEmAsc(
            UUID solicitacaoId
    );
}