package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.PerfilProfissional;
import br.com.conectaobra.domain.enums.SituacaoProfissional;
import br.com.conectaobra.domain.enums.TipoUsuario;

import br.com.conectaobra.dto.ProfissionalPublicoResponse;
import br.com.conectaobra.dto.ProfissionalPublicoDetalheResponse;
import br.com.conectaobra.dto.CategoriaProfissionalResponse;

import br.com.conectaobra.repository.PerfilProfissionalRepository;
import br.com.conectaobra.repository.ProfissionalCategoriaRepository;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.Comparator;
import java.util.List;
import java.util.Locale;

@Service
@Transactional(readOnly = true)
public class ProfissionalPublicoService {

    private final PerfilProfissionalRepository repository;

    private final ProfissionalCategoriaRepository associacaoRepository;

    public ProfissionalPublicoService(
            PerfilProfissionalRepository repository,
            ProfissionalCategoriaRepository associacaoRepository) {

        this.repository = repository;
        this.associacaoRepository = associacaoRepository;
    }

    // Busca pública com filtros e paginação.
    public Page<ProfissionalPublicoResponse> buscar(
            String municipio,
            String uf,
            String categoria,
            int pagina,
            int tamanho) {

        if (pagina < 0) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "A página não pode ser negativa."
            );
        }

        if (tamanho < 1 || tamanho > 50) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "O tamanho da página deve estar entre 1 e 50."
            );
        }

        String municipioFiltro = normalizar(municipio);
        String ufFiltro = normalizar(uf);
        String categoriaFiltro = normalizar(categoria);

        if (ufFiltro != null && !ufFiltro.matches("[A-Za-z]{2}")) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Informe uma UF válida com duas letras."
            );
        }

        Page<PerfilProfissional> profissionais =
                repository.buscarProfissionaisPublicos(
                        SituacaoProfissional.ATIVO,
                        TipoUsuario.PROFISSIONAL,
                        municipioFiltro == null ? "" : municipioFiltro,
                        ufFiltro == null
                                ? ""
                                : ufFiltro.toUpperCase(Locale.ROOT),
                        categoriaFiltro == null ? "" : categoriaFiltro,
                        PageRequest.of(pagina, tamanho)
                );

        return profissionais.map(this::converter);
    }

    // Consulta os detalhes públicos de um profissional.
    public ProfissionalPublicoDetalheResponse obterDetalhe(
            java.util.UUID profissionalId) {

        PerfilProfissional perfil = repository.findById(profissionalId)
                .filter(p ->
                        p.getSituacao() == SituacaoProfissional.ATIVO
                        && p.getUsuario() != null
                        && Boolean.TRUE.equals(p.getUsuario().getAtivo())
                        && p.getUsuario().getTipo() == TipoUsuario.PROFISSIONAL
                )
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Profissional não encontrado."
                ));

        List<CategoriaProfissionalResponse> categorias =
                associacaoRepository.findByProfissional_Id(perfil.getId())
                        .stream()
                        .filter(a ->
                                Boolean.TRUE.equals(
                                        a.getCategoria().getAtiva()
                                )
                        )
                        .map(a -> new CategoriaProfissionalResponse(
                                a.getCategoria().getId(),
                                a.getCategoria().getNome()
                        ))
                        .sorted(Comparator.comparing(
                                CategoriaProfissionalResponse::nome,
                                String.CASE_INSENSITIVE_ORDER
                        ))
                        .toList();

        return new ProfissionalPublicoDetalheResponse(
                perfil.getId(),
                perfil.getUsuario().getNome(),
                perfil.getDescricao(),
                perfil.getWhatsappE164(),
                perfil.getMunicipio(),
                perfil.getUf(),
                perfil.getFotoUrl(),
                categorias
        );
    }

    private ProfissionalPublicoResponse converter(
            PerfilProfissional perfil) {

        return new ProfissionalPublicoResponse(
                perfil.getId(),
                perfil.getUsuario().getNome(),
                perfil.getDescricao(),
                perfil.getMunicipio(),
                perfil.getUf(),
                perfil.getFotoUrl()
        );
    }

    private String normalizar(String valor) {

        if (valor == null || valor.isBlank()) {
            return null;
        }

        return valor.trim();
    }
}