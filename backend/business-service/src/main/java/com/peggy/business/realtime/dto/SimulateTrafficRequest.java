package com.peggy.business.realtime.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SimulateTrafficRequest implements Serializable {
    private static final long serialVersionUID = 1L;

    /**
     * Number of burst messages to simulate
     */
    private Integer messageCount;

    /**
     * Number of mock clients to simulate (0 to 10)
     */
    private Integer mockClients;

    /**
     * Target pocket ID for simulation
     */
    private Long pocketId;
}
