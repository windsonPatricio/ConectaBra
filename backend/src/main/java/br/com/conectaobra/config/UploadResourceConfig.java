package br.com.conectaobra.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.nio.file.Path;
import java.nio.file.Paths;

@Configuration
public class UploadResourceConfig implements WebMvcConfigurer {

    private final Path diretorio;

    public UploadResourceConfig(
            @Value("${app.upload.diretorio}") String diretorio) {

        this.diretorio = Paths.get(diretorio)
                .toAbsolutePath()
                .normalize();
    }

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {

        String localizacao = diretorio.toUri().toString();

        if (!localizacao.endsWith("/")) {
            localizacao += "/";
        }

        registry.addResourceHandler("/uploads/perfis/**")
                .addResourceLocations(localizacao);
    }
}