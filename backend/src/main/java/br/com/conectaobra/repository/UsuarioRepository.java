package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.Usuario;
import org.springframework.data.jpa.repository.JpaRepository;

import br.com.conectaobra.domain.enums.TipoUsuario;

import java.util.Optional;
import java.util.UUID;

public interface UsuarioRepository
        extends JpaRepository<Usuario, UUID> {

    Optional<Usuario> findByEmailIgnoreCase(String email);

    boolean existsByEmailIgnoreCase(String email);

    long countByTipo(TipoUsuario tipo);

}