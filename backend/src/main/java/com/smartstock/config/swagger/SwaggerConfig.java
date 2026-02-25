package com.smartstock.config.swagger;

import io.swagger.v3.oas.annotations.enums.SecuritySchemeType;
import io.swagger.v3.oas.annotations.security.SecurityScheme;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Contact;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.info.License;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
@SecurityScheme(
    name = "bearerAuth",
    type = SecuritySchemeType.HTTP,
    bearerFormat = "JWT",
    scheme = "bearer"
)
public class SwaggerConfig {

    @Bean
    public OpenAPI smartStockOpenAPI() {
        return new OpenAPI()
            .info(new Info()
                .title("SmartStock AI API")
                .description("AI-Powered Stock Analysis Platform for Indian Markets (NSE/BSE)")
                .version("1.0.0")
                .contact(new Contact()
                    .name("SmartStock AI Team")
                    .email("support@smartstock.ai"))
                .license(new License()
                    .name("Proprietary")
                    .url("https://smartstock.ai/terms")));
    }
}
