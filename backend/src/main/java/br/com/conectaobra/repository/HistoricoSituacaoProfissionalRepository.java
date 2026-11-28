
package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.HistoricoSituacaoProfissional;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface HistoricoSituacaoProfissionalRepository
        extends JpaRepository<HistoricoSituacaoProfissional, UUID> {

    List<HistoricoSituacaoProfissional>
            findByPerfilProfissional_IdOrderByCriadoEmDesc(
                    UUID perfilProfissionalId
            );
}
