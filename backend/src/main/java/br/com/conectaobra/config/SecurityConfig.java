package br.com.conectaobra.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;

import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;

import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

import org.springframework.security.web.SecurityFilterChain;

import jakarta.servlet.DispatcherType;

import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.oauth2.server.resource.authentication.JwtGrantedAuthoritiesConverter;

import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;
import java.util.List;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

    @Bean
    public SecurityFilterChain securityFilterChain(
            HttpSecurity http) throws Exception {

        http
            .csrf(AbstractHttpConfigurer::disable)

            .cors(cors ->
                cors.configurationSource(corsConfigurationSource())
            ) // configuracao para o acesso no chrome

            .sessionManagement(session ->
                session.sessionCreationPolicy(
                    SessionCreationPolicy.STATELESS
                )
            )

            .formLogin(AbstractHttpConfigurer::disable)
            .httpBasic(AbstractHttpConfigurer::disable)

            .oauth2ResourceServer(oauth2 -> oauth2
                .jwt(jwt -> jwt
                    .jwtAuthenticationConverter(
                        jwtAuthenticationConverter()
                    )
                )
            )

            .exceptionHandling(exceptions -> exceptions
                .authenticationEntryPoint((request, response, ex) ->
                    response.sendError(
                        HttpStatus.UNAUTHORIZED.value()
                    )
                )
                .accessDeniedHandler((request, response, ex) ->
                    response.sendError(
                        HttpStatus.FORBIDDEN.value()
                    )
                )
            )

            .authorizeHttpRequests(auth -> auth

                // Requisições de preflight
                .requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()
                .dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()

                // Endpoints públicos de saúde
                .requestMatchers(
                    HttpMethod.GET,
                    "/api/health",
                    "/actuator/health"
                ).permitAll()

                // Consulta pública de categorias
                .requestMatchers(
                    HttpMethod.GET,
                    "/api/categorias"
                ).permitAll()

                // Visualização pública das fotos de perfil
                .requestMatchers(
                    HttpMethod.GET,
                    "/uploads/perfis/**"
                ).permitAll()

                // Busca pública de profissionais
                .requestMatchers(
                    HttpMethod.GET,
                    "/api/profissionais",
                    "/api/profissionais/**"
                ).permitAll()

                // Consulta pública de avaliações dos profissionais
                .requestMatchers(
                    HttpMethod.GET,
                    "/api/avaliacoes/profissional/**"
                ).permitAll()

                // Cadastro, login e recuperação de senha
                .requestMatchers(
                    HttpMethod.POST,
                    "/api/auth/cadastro",
                    "/api/auth/login",
                    "/api/auth/recuperacao-senha/solicitar",
                    "/api/auth/recuperacao-senha/redefinir"
                ).permitAll()

                // Ambiente exclusivo do administrador
                .requestMatchers("/api/admin/**")
                    .hasRole("ADMIN")

                // Envio de foto exige autenticação
                .requestMatchers(
                    HttpMethod.POST,
                    "/api/perfil-profissional/me/foto"
                ).authenticated()

                // Demais funcionalidades exigem autenticação
                .anyRequest().authenticated()
            );

        return http.build();
    }

    @Bean
public CorsConfigurationSource corsConfigurationSource() {

    CorsConfiguration configuration = new CorsConfiguration();

    configuration.setAllowedOrigins(
        List.of(
            "http://localhost:7357",
            "http://localhost:5173"
        )
    );

    configuration.setAllowedMethods(
        List.of("GET", "POST", "PATCH", "PUT", "DELETE", "OPTIONS")
    );

    configuration.setAllowedHeaders(
        List.of("Authorization", "Content-Type", "Accept")
    );

    configuration.setAllowCredentials(false);

    configuration.setMaxAge(3600L);

    UrlBasedCorsConfigurationSource source =
        new UrlBasedCorsConfigurationSource();

    source.registerCorsConfiguration("/**", configuration);

    return source;
} //configuracao para acesso no chrome

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public JwtAuthenticationConverter jwtAuthenticationConverter() {

    JwtGrantedAuthoritiesConverter authoritiesConverter =
            new JwtGrantedAuthoritiesConverter();

    authoritiesConverter.setAuthoritiesClaimName("roles");
    authoritiesConverter.setAuthorityPrefix("ROLE_");

    JwtAuthenticationConverter converter =
            new JwtAuthenticationConverter();

    converter.setJwtGrantedAuthoritiesConverter(
            authoritiesConverter
    );

        return converter;
    }
}