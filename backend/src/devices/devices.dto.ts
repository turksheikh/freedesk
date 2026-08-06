import { IsString, IsOptional } from 'class-validator';

export class CreateDeviceDto {
  @IsString()
  name: string;

  @IsString()
  rustdeskId: string;

  @IsString()
  rustdeskPassword: string;

  @IsString()
  @IsOptional()
  userId?: string;
}