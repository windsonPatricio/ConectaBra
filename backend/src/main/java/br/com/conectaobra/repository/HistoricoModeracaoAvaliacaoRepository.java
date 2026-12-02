
package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.HistoricoModeracaoAvaliacao;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface HistoricoModeracaoAvaliacaoRepository
        extends JpaRepository<HistoricoModeracaoAvaliacao, UUID> {

    List<HistoricoModeracaoAvaliacao>
            findByAvaliacao_IdOrderByCriadoEmDesc(UUID avaliacaoId);
}
