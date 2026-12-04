
package br.com.conectaobra.service;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.web.server.ResponseStatusException;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;

class AnexoSolicitacaoStorageServiceTest {

    @TempDir
    Path diretorio;

    private AnexoSolicitacaoStorageService storage;

    @BeforeEach
    void configurar() {
        storage = new AnexoSolicitacaoStorageService(
                diretorio.toString()
        );
    }

    @Test
    void deveArmazenarLerEExcluirImagemJpeg() throws Exception {

        byte[] conteudo = {
                (byte) 0xFF,
                (byte) 0xD8,
                (byte) 0xFF,
                0x01,
                0x02,
                0x03
        };

        // O MIME informado pelo cliente é intencionalmente diferente.
        // O serviço deve identificar o formato pelo conteúdo real.
        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "foto.png",
                "image/png",
                conteudo
        );

        var resultado = storage.salvar(arquivo);

        assertNotNull(resultado.nomeArquivo());
        assertTrue(
                resultado.nomeArquivo().matches(
                        "[a-fA-F0-9-]{36}\\.jpg"
                )
        );

        assertEquals("image/jpeg", resultado.tipoMime());

        Path caminho = storage.localizar(
                resultado.nomeArquivo()
        );

        assertTrue(Files.isRegularFile(caminho));
        assertArrayEquals(conteudo, storage.ler(resultado.nomeArquivo()));

        storage.excluir(resultado.nomeArquivo());

        assertFalse(Files.exists(caminho));

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> storage.localizar(resultado.nomeArquivo())
        );

        assertEquals(
                HttpStatus.NOT_FOUND.value(),
                excecao.getStatusCode().value()
        );
    }

    @Test
    void deveIdentificarEArmazenarImagemPng() {

        byte[] conteudo = {
                (byte) 0x89,
                0x50,
                0x4E,
                0x47,
                0x0D,
                0x0A,
                0x1A,
                0x0A
        };

        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "foto.png",
                "application/octet-stream",
                conteudo
        );

        var resultado = storage.salvar(arquivo);

        assertTrue(resultado.nomeArquivo().endsWith(".png"));
        assertEquals("image/png", resultado.tipoMime());

        assertArrayEquals(
                conteudo,
                storage.ler(resultado.nomeArquivo())
        );
    }

    @Test
    void deveIdentificarEArmazenarImagemWebp() {

        byte[] conteudo = {
                'R', 'I', 'F', 'F',
                0x00, 0x00, 0x00, 0x00,
                'W', 'E', 'B', 'P'
        };

        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "foto.webp",
                "image/webp",
                conteudo
        );

        var resultado = storage.salvar(arquivo);

        assertTrue(resultado.nomeArquivo().endsWith(".webp"));
        assertEquals("image/webp", resultado.tipoMime());

        assertArrayEquals(
                conteudo,
                storage.ler(resultado.nomeArquivo())
        );
    }

    @Test
    void naoDeveArmazenarArquivoVazioOuNulo() {

        MockMultipartFile vazio = new MockMultipartFile(
                "arquivo",
                "foto.jpg",
                "image/jpeg",
                new byte[0]
        );

        ResponseStatusException excecaoVazio = assertThrows(
                ResponseStatusException.class,
                () -> storage.salvar(vazio)
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecaoVazio.getStatusCode().value()
        );

        ResponseStatusException excecaoNulo = assertThrows(
                ResponseStatusException.class,
                () -> storage.salvar(null)
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecaoNulo.getStatusCode().value()
        );
    }

    @Test
    void naoDeveArmazenarArquivoAcimaDeCincoMb() {

        byte[] conteudo = new byte[
                (int) (5L * 1024 * 1024 + 1)
        ];

        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "foto.jpg",
                "image/jpeg",
                conteudo
        );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> storage.salvar(arquivo)
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecao.getStatusCode().value()
        );

        try (var arquivos = Files.list(diretorio)) {
            assertEquals(0, arquivos.count());
        } catch (Exception e) {
            fail("Não foi possível verificar o diretório temporário.", e);
        }
    }

    @Test
    void naoDeveAceitarFormatoDeArquivoInvalido() {

        byte[] conteudo = "arquivo nao suportado".getBytes();

        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "documento.pdf",
                "application/pdf",
                conteudo
        );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> storage.salvar(arquivo)
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecao.getStatusCode().value()
        );

        try (var arquivos = Files.list(diretorio)) {
            assertEquals(0, arquivos.count());
        } catch (Exception e) {
            fail("Não foi possível verificar o diretório temporário.", e);
        }
    }

    @Test
    void naoDevePermitirCaminhoDeArquivoManipulado() {

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> storage.localizar("../arquivo.jpg")
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecao.getStatusCode().value()
        );

        assertThrows(
                ResponseStatusException.class,
                () -> storage.excluir("../../arquivo.png")
        );
    }
}
