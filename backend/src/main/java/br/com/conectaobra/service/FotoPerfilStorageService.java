package br.com.conectaobra.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardOpenOption;
import java.util.UUID;

@Service
public class FotoPerfilStorageService {

    private static final long TAMANHO_MAXIMO =
            5L * 1024 * 1024;

    private final Path diretorio;
    private final String urlPublica;

    public FotoPerfilStorageService(
            @Value("${app.upload.diretorio}") String diretorio,
            @Value("${app.upload.url-publica}") String urlPublica) {

        this.diretorio = Paths.get(diretorio)
                .toAbsolutePath()
                .normalize();

        this.urlPublica = urlPublica.replaceAll("/+$", "");
    }

    public String salvar(MultipartFile arquivo) {

        if (arquivo == null || arquivo.isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Selecione uma imagem."
            );
        }

        if (arquivo.getSize() > TAMANHO_MAXIMO) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "A imagem deve ter no máximo 5 MB."
            );
        }

        try {
            byte[] conteudo = arquivo.getBytes();

            String extensao = identificarFormato(conteudo);

            String nomeArquivo =
                    UUID.randomUUID() + "." + extensao;

            Files.createDirectories(diretorio);

            Path destino = diretorio.resolve(nomeArquivo)
                    .normalize();

            if (!destino.startsWith(diretorio)) {
                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "Caminho de arquivo inválido."
                );
            }

            Files.write(
                    destino,
                    conteudo,
                    StandardOpenOption.CREATE_NEW,
                    StandardOpenOption.WRITE
            );

            return urlPublica + "/" + nomeArquivo;

        } catch (IOException e) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Não foi possível armazenar a foto."
            );
        }
    }

    public void excluirPorUrl(String url) {

        if (url == null || url.isBlank()) {
            return;
        }

        String prefixo = urlPublica + "/";

        if (!url.startsWith(prefixo)) {
            return;
        }

        String nomeArquivo = url.substring(prefixo.length());

        if (!nomeArquivo.matches(
                "[a-fA-F0-9-]{36}\\.(jpg|png|webp)")) {
            return;
        }

        Path arquivo = diretorio.resolve(nomeArquivo).normalize();

        if (!arquivo.startsWith(diretorio)) {
            return;
        }

        try {
            Files.deleteIfExists(arquivo);
        } catch (IOException e) {
            throw new IllegalStateException(
                    "Não foi possível excluir a foto anterior.", e
            );
        }
    }

    private String identificarFormato(byte[] bytes) {

        // JPEG
        if (bytes.length >= 3
                && (bytes[0] & 0xFF) == 0xFF
                && (bytes[1] & 0xFF) == 0xD8
                && (bytes[2] & 0xFF) == 0xFF) {
            return "jpg";
        }

        // PNG
        if (bytes.length >= 8
                && (bytes[0] & 0xFF) == 0x89
                && bytes[1] == 0x50
                && bytes[2] == 0x4E
                && bytes[3] == 0x47
                && bytes[4] == 0x0D
                && bytes[5] == 0x0A
                && bytes[6] == 0x1A
                && bytes[7] == 0x0A) {
            return "png";
        }

        // WEBP
        if (bytes.length >= 12
                && bytes[0] == 'R'
                && bytes[1] == 'I'
                && bytes[2] == 'F'
                && bytes[3] == 'F'
                && bytes[8] == 'W'
                && bytes[9] == 'E'
                && bytes[10] == 'B'
                && bytes[11] == 'P') {
            return "webp";
        }

        throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Formato inválido. Envie JPEG, PNG ou WEBP."
        );
    }
}