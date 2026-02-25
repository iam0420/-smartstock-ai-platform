package com.smartstock;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.data.jpa.repository.config.EnableJpaAuditing;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * SmartStock AI - Main Application Entry Point
 *
 * AI-Powered Stock Analysis Platform for Indian Markets (NSE/BSE)
 *
 * Architecture: Modular Monolith with DDD
 * Security: JWT + RBAC + Rate Limiting
 * AI: Spring AI with OpenAI-compatible endpoints
 */
@SpringBootApplication
@EnableJpaAuditing
@EnableCaching
@EnableAsync
@EnableScheduling
public class SmartStockApplication {

    public static void main(String[] args) {
        SpringApplication.run(SmartStockApplication.class, args);
    }
}
