

 ########################################################################## 
 #  bg_texture.gd                                                               # 
 ########################################################################## 
 #                         This file is part of:                          # 
 #                             Opencfa                                    # 
 #                        https://github.com/opencfa/opencfa              # 
 ########################################################################## 
 # Copyright (c) 2020-present OpenCFA contributors (see AUTHORS.md). # 
 # Copyright (c) 2020-2026 A.S.Sajith.                  # 
 # See license.md for details
  ########################################################################## 

# Attach to your **BGTexture** TextureRect node. *(Remember to run the Python UDP script externally for this to work).*

extends TextureRect


#var udp_peer : PacketPeerUDP
#var port := 4242


#var cam_image := Image.new()
#var cam_texture : ImageTexture


func _ready():
	set_process(false)


func start_listening():
	#udp_peer = PacketPeerUDP.new()
	#var err = udp_peer.bind(port)
	#
	#if err == OK:
		#print("Webcam listener started on port: ", port)
		#set_process(true)
	#else:
		#print("Failed to bind UDP port: ", err)
	pass

func stop_listening():
	#set_process(false)
	#if udp_peer != null:
		#udp_peer.close()
		#udp_peer = null
	#print("Webcam listener stopped.")
	pass

#
#func _process(_delta):
	#if udp_peer == null: return
	#
	#var packets_available = udp_peer.get_available_packet_count()
	#if packets_available > 0:
		#var packet : PackedByteArray
		#
		#while udp_peer.get_available_packet_count() > 0:
			#packet = udp_peer.get_packet()
			#
		#var err = cam_image.load_jpg_from_buffer(packet)
		#
		#if err == OK:
			#if cam_texture == null:
				#cam_texture = ImageTexture.create_from_image(cam_image)
			#else:
				#cam_texture.update(cam_image)
			#
			#if texture != cam_texture:
				#texture = cam_texture
