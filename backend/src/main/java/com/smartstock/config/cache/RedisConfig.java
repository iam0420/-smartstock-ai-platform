package com.smartstock.config.cache;

import org.springframework.cache.CacheManager;
import org.springframework.cache.annotation.CachingConfigurer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.cache.RedisCacheConfiguration;
import org.springframework.data.redis.cache.RedisCacheManager;
import org.springframework.data.redis.connection.RedisConnectionFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.serializer.GenericJackson2JsonRedisSerializer;
import org.springframework.data.redis.serializer.RedisSerializationContext;
import org.springframework.data.redis.serializer.StringRedisSerializer;

import java.time.Duration;
import java.util.HashMap;
import java.util.Map;

@Configuration
public class RedisConfig implements CachingConfigurer {

    @Bean
    public RedisTemplate<String, Object> redisTemplate(RedisConnectionFactory factory) {
        RedisTemplate<String, Object> template = new RedisTemplate<>();
        template.setConnectionFactory(factory);
        template.setKeySerializer(new StringRedisSerializer());
        template.setValueSerializer(new GenericJackson2JsonRedisSerializer());
        template.setHashKeySerializer(new StringRedisSerializer());
        template.setHashValueSerializer(new GenericJackson2JsonRedisSerializer());
        return template;
    }

    @Bean
    public CacheManager cacheManager(RedisConnectionFactory factory) {
        RedisCacheConfiguration defaultConfig = RedisCacheConfiguration.defaultCacheConfig()
                .serializeKeysWith(RedisSerializationContext.SerializationPair
                        .fromSerializer(new StringRedisSerializer()))
                .serializeValuesWith(RedisSerializationContext.SerializationPair
                        .fromSerializer(new GenericJackson2JsonRedisSerializer()))
                .disableCachingNullValues();

        Map<String, RedisCacheConfiguration> cacheConfigs = new HashMap<>();

        // Live quotes - cache 1 minute (like Groww refreshes)
        cacheConfigs.put("quotes", defaultConfig.entryTtl(Duration.ofMinutes(1)));

        // Batch quotes - cache 1 minute
        cacheConfigs.put("batchQuotes", defaultConfig.entryTtl(Duration.ofMinutes(1)));

        // Market indices - cache 30 seconds
        cacheConfigs.put("indices", defaultConfig.entryTtl(Duration.ofSeconds(30)));

        // Yahoo search - cache 5 minutes
        cacheConfigs.put("yahooSearch", defaultConfig.entryTtl(Duration.ofMinutes(5)));

        // Stock search - cache 10 minutes
        cacheConfigs.put("stockSearch", defaultConfig.entryTtl(Duration.ofMinutes(10)));

        // Top stocks - cache 5 minutes
        cacheConfigs.put("topStocks", defaultConfig.entryTtl(Duration.ofMinutes(5)));

        // AI analyses - cache 30 minutes
        cacheConfigs.put("analyses", defaultConfig.entryTtl(Duration.ofMinutes(30)));

        return RedisCacheManager.builder(factory)
                .cacheDefaults(defaultConfig.entryTtl(Duration.ofMinutes(10)))
                .withInitialCacheConfigurations(cacheConfigs)
                .transactionAware()
                .build();
    }
}
