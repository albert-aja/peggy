package com.peggy.business.pocketcollab.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface PocketInvitationMapper extends BaseMapper<PocketInvitation> {

	@Select("SELECT * FROM pocket_invitations WHERE id = #{id} AND deleted = 0 FOR UPDATE")
	PocketInvitation selectForUpdate(@Param("id") Long id);
}
