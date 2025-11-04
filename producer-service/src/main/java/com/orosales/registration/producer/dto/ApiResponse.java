package com.orosales.registration.producer.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Standard API Response wrapper
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ApiResponse implements Serializable {

    private static final long serialVersionUID = 1L;

    @JsonProperty("message")
    private String message;

    @JsonProperty("count")
    private Integer count;

    @JsonProperty("success")
    private boolean success;

    public static ApiResponse success(String message, Integer count) {
        return ApiResponse.builder()
                .message(message)
                .count(count)
                .success(true)
                .build();
    }

    public static ApiResponse error(String message) {
        return ApiResponse.builder()
                .message(message)
                .success(false)
                .build();
    }
}
