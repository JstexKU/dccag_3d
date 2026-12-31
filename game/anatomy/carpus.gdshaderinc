uniform mat4 palm;
uniform vec2 wrist_size;
uniform float length_arm;
uniform float side;

void transport_wrist(inout vec3 point,inout vec3 norm,bool shell){
 if(length_arm<=0.)return;
 float t=-point.y/length_arm;
 if(t>.62){
  vec3 down=vec3(0.,-1.,0.);
  vec3 axis=-palm[1].xyz;
  float weight=smoothstep(.65,1.06,t);
  vec3 tangent=normalize(mix(down,axis,weight));
  vec3 radial=vec3(point.x,0.,point.z);
  float old_radius=length(radial);
  // Transport the ellipse without rolling the mesh through itself.
  vec3 ray=radial/max(old_radius,.00001);
  ray-=(down+tangent)*dot(ray,tangent)/max(.01,1.+dot(down,tangent));
  vec3 across=normalize(palm[0].xyz-tangent*dot(tangent,palm[0].xyz));
  vec3 front=cross(tangent,across);
  float x=dot(ray,across);
  float z=dot(ray,front);
  vec2 radii=wrist_size*vec2(1.+.065*max(0.,side*x),1.+.05*z);
  float radius=1./max(1.,length(vec2(x,z)/radii));
  float tip=smoothstep(.979,1.046,t);
  vec3 center=mix(down*length_arm,palm[3].xyz,weight);
  center+=mix(down,axis,weight*.76)*length_arm*(t-1.);
  if(shell){
   // Keep thickness, seams and flared hems. Transport the normal with
   // the section instead of replacing it by the skin's radial normal.
   point=center+ray*old_radius;
   vec3 turn=cross(down,tangent);
   norm=norm+cross(turn,norm)+cross(turn,cross(turn,norm))/max(.01,1.+dot(down,tangent));
   return;
  }
  point=center+ray*mix(old_radius,radius*(1.-.33*tip),weight);
  if(old_radius>.0001){
   vec3 normal=normalize(across*x/(radii.x*radii.x)+front*z/(radii.y*radii.y));
   norm=normalize(mix(norm,normal,weight));
  }
 }
}

void bend_wrist(inout vec3 point,inout vec3 norm){
 transport_wrist(point,norm,false);
}
